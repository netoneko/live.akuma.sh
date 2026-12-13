#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-3-Clause
"""notices.py PUBLIC_DIR --packages FILE --crates FILE --akuma REV --unkernel REV [--alpine 3.24] [--cache DIR]

Writes PUBLIC_DIR/NOTICES.md (what the site serves, under which license, and where its source is),
PUBLIC_DIR/licenses/<SPDX-ID>.txt (the full text of every license named) and PUBLIC_DIR/sources/alpine/ (for every
installed Alpine package under a GPL/LGPL license: its aports directory at the commit it was built from, and its
upstream tarball from Alpine's distfiles mirror), so the GPL'd binaries travel with their corresponding source.
The kernel's own corresponding source (sources/akuma-wasm-*.tar.gz) is made by build.sh with `git archive`.

--packages is mkrootfs.sh's NAME<TAB>VERSION<TAB>LICENSE<TAB>ORIGIN<TAB>COMMIT list; --crates is
`cargo tree --format '{p}\t{l}\t{r}'` output for the kernel module.
"""
import argparse, io, os, re, sys, tarfile, urllib.error, urllib.request

SPDX = "https://raw.githubusercontent.com/spdx/license-list-data/v3.26.0/text/{}.txt"
APORTS = "https://gitlab.alpinelinux.org/alpine/aports/-/archive/{c}/aports.tar.gz?path={r}/{o}"
REPOS = ("main", "community")  # an origin is in one of them; the installed db does not say which
DISTFILES = "https://distfiles.alpinelinux.org/distfiles/v{v}/{f}"

ap = argparse.ArgumentParser()
ap.add_argument("public")
ap.add_argument("--packages", required=True)
ap.add_argument("--crates", required=True)
ap.add_argument("--akuma", required=True, help="Akuma commit")
ap.add_argument("--unkernel", required=True, help="unkernel commit")
ap.add_argument("--akuma-url", default="https://github.com/netoneko/akuma")
ap.add_argument("--unkernel-url", default="https://github.com/netoneko/unkernel")
ap.add_argument("--kernel-source", required=True, help="the kernel's source archive, relative to PUBLIC_DIR")
ap.add_argument("--alpine", default="3.24")
ap.add_argument("--cache", default=os.path.expanduser("~/.cache/live.akuma.sh"))
ap.add_argument("--extra-license", action="append", default=[], help="ID=PATH: a license text taken from a file")
ap.add_argument("--components", help="TSV of extra rootfs components (name, version, license, source URL, copyright)")
o = ap.parse_args()

os.makedirs(o.cache, exist_ok=True)


def fetch(url, name):
    """url -> bytes, cached under --cache by name; None on a 404."""
    path = os.path.join(o.cache, name)
    if not os.path.exists(path):
        try:
            with urllib.request.urlopen(url, timeout=60) as r:
                data = r.read()
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return None
            raise
        with open(path + ".part", "wb") as f:
            f.write(data)
        os.replace(path + ".part", path)
    return open(path, "rb").read()


def spdx_ids(expr):
    return [t for t in re.split(r"[\s()]+", expr) if t and t not in ("AND", "OR", "WITH")]


pkgs = [l.rstrip("\n").split("\t") for l in open(o.packages) if l.strip()]
crates = []
seen = set()
for l in open(o.crates):
    f = l.rstrip("\n").split("\t")
    if len(f) < 2 or f[0] in seen or f[0].startswith("akuma"):
        continue
    seen.add(f[0])
    crates.append((f[0].replace(" (*)", ""), f[1] or "unknown", f[2] if len(f) > 2 else ""))

lic_dir = os.path.join(o.public, "licenses")
src_dir = os.path.join(o.public, "sources", "alpine")
os.makedirs(lic_dir, exist_ok=True)
os.makedirs(src_dir, exist_ok=True)

# Every license named anywhere below, as a full text. LGPL-3.0 is a set of additions to GPL-3.0, so it needs both.
ids = {"GPL-2.0-or-later", "BSD-2-Clause", "BSD-3-Clause", "MIT", "Apache-2.0"}
for p in pkgs:
    ids.update(spdx_ids(p[2]))
for c in crates:
    ids.update(spdx_ids(c[1].replace("/", " OR ")))
components = [l.rstrip("\n").split("\t") for l in open(o.components) if l.strip()] if o.components else []
for c in components:
    ids.update(i for i in spdx_ids(c[2]) if i not in ("see", "repository"))
if any(i.startswith("LGPL-3.0") for i in ids):
    ids.add("GPL-3.0-only")
local = dict(e.split("=", 1) for e in o.extra_license)
for i, path in local.items():  # texts that are not SPDX ids (a project's own LICENSE file) are copied as named
    if i not in ids:
        open(os.path.join(lic_dir, f"{i}.txt"), "wb").write(open(path, "rb").read())
for i in sorted(ids):
    if i in local:
        text = open(local[i], "rb").read()
    else:
        text = fetch(SPDX.format(i), f"spdx-{i}.txt")
        if text is None:
            sys.exit(f"no SPDX text for {i!r}")
    open(os.path.join(lic_dir, f"{i}.txt"), "wb").write(text)

# Corresponding source for the copyleft packages: aports at the build's commit, plus the upstream tarballs.
copyleft = {}
repo_of = {}  # origin -> the aports repository its recipe was found in (main unless a fetch said otherwise)
for name, ver, lic, origin, commit in pkgs:
    if "GPL" not in lic or origin in copyleft:
        continue
    files = []
    aports = None
    for repo in REPOS:
        aports = fetch(APORTS.format(c=commit, r=repo, o=origin), f"aports-{repo}-{origin}-{commit}.tar.gz")
        if aports is not None:
            repo_of[origin] = repo
            break
    if aports is None:
        sys.exit(f"aports {origin}@{commit}: not found in {', '.join(REPOS)}")
    fn = f"aports-{origin}-{commit[:12]}.tar.gz"
    open(os.path.join(src_dir, fn), "wb").write(aports)
    files.append(fn)
    # The upstream tarballs: source= entries that are URLs, with $pkgver/$pkgname substituted (NAME::URL renames).
    apkbuild = ""
    with tarfile.open(fileobj=io.BytesIO(aports)) as t:
        for m in t.getmembers():
            if m.name.endswith(f"{repo_of[origin]}/{origin}/APKBUILD"):
                apkbuild = t.extractfile(m).read().decode()
    pkgver = re.search(r"^pkgver=(\S+)", apkbuild, re.M).group(1)
    m = re.search(r'^source="([^"]*)"', apkbuild, re.M | re.S)
    for ent in (m.group(1).split() if m else []):
        ent = ent.replace("${pkgver}", pkgver).replace("$pkgver", pkgver).replace("${pkgname}", origin).replace("$pkgname", origin)
        # The recipe's own one-word helpers (`_commit=...`, tcc's snapshot URL names one).
        for var, val in re.findall(r"^(_\w+)=([^\s$\"'`]+)$", apkbuild, re.M):
            ent = ent.replace("${%s}" % var, val).replace("$" + var, val)
        if "://" not in ent or "$" in ent:
            continue
        local_name, _, url = ent.partition("::") if "::" in ent else (ent.rsplit("/", 1)[-1], "", ent)
        data = fetch(DISTFILES.format(v=o.alpine, f=local_name), local_name) or fetch(url, local_name)
        if data is None:
            print(f"warning: {origin}: no tarball {local_name} ({url})", file=sys.stderr)
            files.append(f"(missing: {url})")
            continue
        open(os.path.join(src_dir, local_name), "wb").write(data)
        files.append(local_name)
    copyleft[origin] = files

ln = lambda i: f"[{i}](licenses/{i}.txt)" if os.path.exists(os.path.join(lic_dir, f"{i}.txt")) else i
lic_links = lambda e: re.sub(r"[A-Za-z0-9.+-]+", lambda m: ln(m.group(0)) if m.group(0) not in ("AND", "OR", "WITH") else m.group(0), e)

out = []
w = out.append
w("# Notices\n")
w("What this site serves, the license each part is under, and where its source is. Everything here is free")
w("software; the GPL'd parts are listed with their **corresponding source**, which is served from this site too")
w("(`sources/`) so the binaries and their source always travel together.\n")
w("The page itself (`index.html`, `config.json`) and its build scripts (`scripts/serve.py`, the relay, too) are BSD-3-Clause, from")
w("<https://github.com/netoneko/live.akuma.sh>; `index.html` is derived from unkernel's `poc/akuma/shell.html` (MIT).\n")
w("## The kernel module (`akuma.wasm`)\n")
w("One WebAssembly module, linked from:\n")
w(f"- **Akuma** — the kernel (`crates/akuma-kernel-wasm`, `crates/akuma-kernel-wasm-core` and the Akuma crates they use),")
w(f"  {ln('BSD-2-Clause')}, Copyright (c) 2026 Kirill Maksimov and Akuma contributors. Commit `{o.akuma}`, <{o.akuma_url}>.")
w(f"- **kwemu** — the AArch64 CPU emulator from unkernel (`src/`, `include/kw_emu.h`), {ln('GPL-2.0-or-later')},")
w(f"  Copyright (c) 2026 Pooya Parsa and unkernel contributors. Commit `{o.unkernel}`, <{o.unkernel_url}>.")
w("- The Rust core library (`core`, `alloc`, `compiler_builtins`), MIT OR Apache-2.0, and these crates:\n")
w("| Crate | License | Repository |")
w("| --- | --- | --- |")
for c in crates:
    w(f"| {c[0]} | {lic_links(c[1].replace('/', ' OR '))} | {c[2]} |")
w("")
w(f"Because kwemu is GPL-2.0-or-later, the module as a whole is distributed under {ln('GPL-2.0-or-later')}.")
w(f"Its complete corresponding source, with the scripts that build it, is [`{o.kernel_source}`]({o.kernel_source})")
w("(Akuma's crates and kwemu at the commits above; `live.akuma.sh/build.sh` is the build).\n")
w("## The host and terminal (`host.js`, `jit-host.js`, `xterm.js`, `addon-fit.js`, `xterm.css`)\n")
w(f"- `host.js` — this repository's `site/host.js`, {ln('BSD-3-Clause')}, Copyright (c) 2026 Kirill Maksimov.")
w(f"- `jit-host.js` — the host half of kwemu's JIT, adapted from unkernel's `test/kwemu-jit-host.js`, {ln('GPL-2.0-or-later')},")
w(f"  Copyright (C) 2026 Pooya Parsa and Kirill Maksimov. Its source is the file itself.")
w(f"- xterm.js 5.5.0 and @xterm/addon-fit 0.10.0, [MIT](licenses/xterm.js-MIT.txt), Copyright (c) 2017-2019 The xterm.js authors, <https://github.com/xtermjs/xterm.js>.\n")
w("## The root file system (`rootfs.tar`, `busybox.elf`)\n")
w(f"Unmodified Alpine Linux {o.alpine} (aarch64, `main`{' and `community`' if 'community' in repo_of.values() else ''}) packages, installed by `scripts/mkrootfs.sh`; `busybox.elf` is")
w("`/bin/busybox.static` from `busybox-static`. Each package's build recipe is in Alpine's aports at the commit shown;")
w("license texts are under `licenses/`.\n")
w("| Package | Version | License | Built from (aports) | Source served here |")
w("| --- | --- | --- | --- | --- |")
for name, ver, lic, origin, commit in pkgs:
    src = ", ".join(f"[{f}](sources/alpine/{f})" if not f.startswith("(") else f for f in copyleft.get(origin, [])) or "—"
    r = repo_of.get(origin, "main")
    w(f"| {name} | {ver} | {lic_links(lic)} | [{r}/{origin}@{commit[:12]}](https://gitlab.alpinelinux.org/alpine/aports/-/tree/{commit}/{r}/{origin}) | {src} |")
w("")
w("Packages whose license is not copyleft link to their recipe only; their upstream source is named in the recipe's")
w("`source=` line. `ca-certificates-bundle` is MPL-2.0: its source is the aports recipe and Mozilla's NSS certificate data.\n")
if components:
    w("## meow.py and its MicroPython (in `rootfs.tar`, `/root/meow.py`)\n")
    w("Built by `scripts/mkmeow.sh` (MicroPython's unix port, static aarch64 musl, cross-built with zig) and added to the")
    w("root file system above. MicroPython's own license text: [MicroPython-MIT](licenses/MicroPython-MIT.txt);")
    w("micropython-lib's: [micropython-lib](licenses/micropython-lib.txt).\n")
    w("| Component | Version | License | Source | Copyright |")
    w("| --- | --- | --- | --- | --- |")
    for name, ver, lic, url, copyright_ in components:
        w(f"| {name} | {ver} | {lic_links(lic) if lic != 'see repository' else lic} | <{url}> | {copyright_} |")
    w("")
    w("Mbed TLS is used under Apache-2.0; nothing GPL-only is linked into the interpreter.\n")
w("## Licenses\n")
w(" · ".join(ln(i) for i in sorted(ids)))
w("")
open(os.path.join(o.public, "NOTICES.md"), "w").write("\n".join(out))
print(f"NOTICES.md: {len(pkgs)} packages, {len(crates)} crates, {len(ids)} licenses, {len(copyleft)} copyleft sources")
