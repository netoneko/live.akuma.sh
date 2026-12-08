#!/usr/bin/env bash
# SPDX-License-Identifier: BSD-3-Clause
#
# The meow.py layer of the root file system: meow.py (github.com/netoneko/meow.py) with the MicroPython it runs on,
# laid out as meow.py's own `venv-micropython/`, so `. scripts/micropython-activate.sh` works in the guest as on Linux.
#
#   scripts/mkmeow.sh OUT_DIR
#
# Writes OUT_DIR/overlay/root/meow.py/ (meow.py at MEOW_REF, `git archive`d, plus venv-micropython/{pyvenv.cfg,
# bin/micropython, bin/activate, lib/{requests,unittest}}, the layout of the user's own venv), OUT_DIR/overlay/usr/bin/
# micropython (a link to it: the interpreter pyvenv.cfg names, so `micropython` works without activating), and
# OUT_DIR/components.tsv (what NOTICES lists for it). No bash: meow.py's Bash tool falls back to /bin/sh. The interpreter is
# MicroPython's unix port, static aarch64 musl, cross-built with zig (kwemu runs aarch64 programs); `requests` and
# `unittest` are micropython-lib's, at the commit the MicroPython tag pins (what `mip.install(..., mpy=False)` installs).
#
# Environment: MP_VERSION (default v1.29.0), MEOW_REPO (default https://github.com/netoneko/meow.py), MEOW_REF (default
# main), ZIG (default unkernel's vendored zig 0.16: UNKERNEL, default ../unkernel), JOBS (default nproc).
set -euo pipefail

[ $# -eq 1 ] || { sed -n 4,14p "$0" >&2; exit 2; }
here="$(cd "$(dirname "$0")/.." && pwd)"
out=$(realpath -m "$1")
mp_version=${MP_VERSION:-v1.29.0}
meow_repo=${MEOW_REPO:-https://github.com/netoneko/meow.py}
meow_ref=${MEOW_REF:-main}
unkernel="${UNKERNEL:-$here/../unkernel}"
zig=${ZIG:-$unkernel/vendor/toolchain/zig-dl/zig-x86_64-linux-0.16.0/zig}
jobs=${JOBS:-$(nproc)}
[ -x "$zig" ] || { echo "no zig at $zig (set ZIG, or build unkernel once so it vendors one)" >&2; exit 1; }

src="$out/src"
mkdir -p "$src" "$out/zigcc"

# zig cc as the `aarch64-zig-` toolchain MicroPython's Makefile drives (CROSS_COMPILE=aarch64-zig-):
# - gcc: zig cc for aarch64 musl. Given several sources under -E, or stdin ('-'), zig cc falls back to the host's
#   /usr/include, so those are preprocessed one source at a time (stdin through a temporary .c file); zig's linker
#   has no -Map/--cref, so those are dropped.
# - ar: zig ar. strip, size: no-ops (zig objcopy cannot strip yet), so the binary ships unstripped.
cat >"$out/zigcc/aarch64-zig-gcc" <<EOF
#!/usr/bin/env python3
import os, subprocess, sys, tempfile
Z = "$zig"
base = [Z, "cc", "-target", "aarch64-linux-musl"]
args = []
for a in sys.argv[1:]:
    if a.startswith("-Wl,") and ("-Map" in a or "--cref" in a):
        parts = [p for p in a[4:].split(",") if not p.startswith("-Map") and p != "--cref"]
        if parts:
            args.append("-Wl," + ",".join(parts))
        continue
    args.append(a)
if "-E" in args:
    srcs = [a for a in args if a == "-" or a.endswith((".c", ".cpp"))]
    flags = [a for a in args if a not in srcs]
    if len(srcs) > 1 or srcs == ["-"]:
        for s in srcs:
            if s == "-":
                with tempfile.NamedTemporaryFile("wb", suffix=".c", delete=False) as t:
                    t.write(sys.stdin.buffer.read())
                    s = t.name
            r = subprocess.run(base + flags + [s])
            if r.returncode:
                sys.exit(r.returncode)
        sys.exit(0)
os.execv(Z, base + args)
EOF
printf '#!/bin/sh\nexec "%s" ar "$@"\n' "$zig" >"$out/zigcc/aarch64-zig-ar"
printf '#!/bin/sh\nexit 0\n' >"$out/zigcc/aarch64-zig-strip"
cp "$out/zigcc/aarch64-zig-strip" "$out/zigcc/aarch64-zig-size"
chmod +x "$out/zigcc/"*

# MicroPython at the tag, with the two submodules this build uses (TLS, and the libraries the unix port freezes).
mp="$src/micropython"
if [ ! -d "$mp/.git" ] || [ "$(git -C "$mp" describe --tags --exact-match 2>/dev/null)" != "$mp_version" ]; then
	rm -rf "$mp"
	git clone -q --depth 1 -b "$mp_version" https://github.com/micropython/micropython "$mp"
fi
git -C "$mp" submodule update -q --init --depth 1 lib/mbedtls lib/micropython-lib
# mpy-cross compiles the frozen modules on this machine: built with the host's own compiler, before the cross build.
make -s -j"$jobs" -C "$mp/mpy-cross" >"$out/mpy-cross-build.log" 2>&1 || { tail -20 "$out/mpy-cross-build.log" >&2; exit 1; }
# FFI off (no libffi for aarch64 here), btree off (berkeley-db wants sys/cdefs.h, which musl lacks; meow.py does not use it).
PATH="$out/zigcc:$PATH" make -s -j"$jobs" -C "$mp/ports/unix" CROSS_COMPILE=aarch64-zig- BUILD=build-aarch64 \
	PROG=micropython-aarch64 MICROPY_PY_FFI=0 MICROPY_PY_BTREE=0 LDFLAGS_EXTRA=-static >"$out/micropython-build.log" 2>&1 ||
	{ tail -20 "$out/micropython-build.log" >&2; exit 1; }
bin="$mp/ports/unix/build-aarch64/micropython-aarch64"

# meow.py at the ref.
meow="$src/meow.py"
[ -d "$meow/.git" ] || git clone -q "$meow_repo" "$meow"
git -C "$meow" fetch -q origin
git -C "$meow" checkout -q --detach "$(git -C "$meow" rev-parse --verify "origin/$meow_ref" 2>/dev/null || echo "$meow_ref")"
meow_rev=$(git -C "$meow" rev-parse HEAD)

ov="$out/overlay"
rm -rf "$ov"
mkdir -p "$ov/root"
git -C "$meow" archive --prefix=meow.py/ HEAD | tar -x -C "$ov/root"
venv="$ov/root/meow.py/venv-micropython"
mkdir -p "$venv/bin" "$venv/lib/requests" "$venv/lib/unittest"
install -m 0755 "$bin" "$venv/bin/micropython"
ln -s ../../scripts/micropython-activate.sh "$venv/bin/activate"
lib="$mp/lib/micropython-lib"
cp "$lib/python-ecosys/requests/requests/__init__.py" "$venv/lib/requests/"
cp "$lib/python-stdlib/unittest/unittest/__init__.py" "$venv/lib/unittest/"
printf '%s\n' "# MicroPython environment marker (analog of a CPython pyvenv.cfg; NOT a CPython venv)" \
	"interpreter = /usr/bin/micropython" "micropython-version = ${mp_version#v}" "lib = ./lib" \
	"packages = requests, unittest" >"$venv/pyvenv.cfg"
mkdir -p "$ov/usr/bin"
ln -s /root/meow.py/venv-micropython/bin/micropython "$ov/usr/bin/micropython"

# For NOTICES: name, version, SPDX license, where it is from, copyright. micropython-lib's modules without their own
# license metadata (these two) are under its MIT terms.
mp_rev=$(git -C "$mp" rev-parse HEAD)
mbedtls=$(git -C "$mp/lib/mbedtls" describe --tags 2>/dev/null || git -C "$mp/lib/mbedtls" rev-parse --short HEAD)
lib_rev=$(git -C "$lib" rev-parse HEAD)
cp "$mp/LICENSE" "$out/micropython-LICENSE.txt"
cp "$lib/LICENSE" "$out/micropython-lib-LICENSE.txt"
{
	printf 'MicroPython (unix port, /root/meow.py/venv-micropython/bin/micropython)\t%s\tMIT\thttps://github.com/micropython/micropython/tree/%s\tCopyright (c) 2013-2026 Damien P. George and MicroPython contributors\n' "$mp_version" "$mp_rev"
	printf 'Mbed TLS (linked into MicroPython)\t%s\tApache-2.0 OR GPL-2.0-or-later\thttps://github.com/Mbed-TLS/mbedtls/tree/%s\tCopyright The Mbed TLS Contributors\n' "$mbedtls" "$mbedtls"
	printf 'micropython-lib requests, unittest (venv-micropython/lib)\t%s\tMIT\thttps://github.com/micropython/micropython-lib/tree/%s\tCopyright (c) 2013-2026 micropython-lib contributors\n' "${lib_rev:0:12}" "$lib_rev"
	meow_lic=$( (grep -qs "Redistribution and use" "$meow/LICENSE" && echo BSD-2-Clause) || echo "see repository")
	printf 'meow.py (/root/meow.py)\t%s\t%s\t%s/tree/%s\tCopyright (c) 2026 Kirill Maksimov\n' "${meow_rev:0:12}" "$meow_lic" "$meow_repo" "$meow_rev"
} >"$out/components.tsv"
echo "meow: $(du -sh "$ov" | cut -f1) in $ov (MicroPython $mp_version, meow.py ${meow_rev:0:12})"
