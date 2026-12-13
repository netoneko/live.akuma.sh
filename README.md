# live.akuma.sh

[Akuma](https://github.com/netoneko/akuma), a Rust kernel, running unmodified aarch64 Alpine userspace (busybox,
apk, curl) in a browser tab. The kernel is compiled to wasm64 with unkernel's **kwemu** AArch64 CPU linked in;
the page is an xterm.js terminal on the kernel's console.

## Try Akuma

- In the browser: <https://live.akuma.sh> (Chrome/Edge 133+, Firefox 134+; no network).
- In a terminal, with real networking (Node 24+):

  ```sh
  curl -fsSL https://live.akuma.sh/run.sh | sh
  curl -fsSL https://live.akuma.sh/run.sh | sh -s -- --sh 'apk add jq && jq --version'   # one command
  ```

  `run.sh` caches the files in `~/.cache/akuma-live` and downloads again only when `version.json` changes.

`public/` is the built site, a plain static directory:

| File | What |
| --- | --- |
| `index.html`, `config.json` | the page (`site/index.html`) and its settings (`proxy`, see below) |
| `akuma.wasm` | the kernel + kwemu (GPL-2.0-or-later as a whole) |
| `host.js`, `jit-host.js` | the JS host (`site/`): BSD-3-Clause, except `jit-host.js` (kwemu's JIT host, adapted from unkernel, GPL-2.0-or-later) |
| `xterm.*`, `addon-fit.js` | the terminal, xterm.js (MIT) |
| `rootfs.tar`, `busybox.elf` | the root file system (`scripts/mkrootfs.sh`) and the shell it starts |
| `NOTICES.md`, `licenses/`, `sources/` | what everything is licensed under, the license texts, and the corresponding source of the GPL'd parts |
| `version.json` | the Akuma and unkernel commits built |

## Build

```sh
./build.sh                 # kernel, rootfs, site, notices -> public/
./build.sh check           # boot public/ in headless Chrome, run a few commands in the shell
scripts/serve.py           # serve public/ on http://127.0.0.1:8765/ with the relay at /tcp, /dns
PROXY=wss://relay.example/tcp ./build.sh site    # point the page at a TCP relay
PACKAGES="vim git" ./build.sh rootfs notices     # more packages in the root
MEOW=1 TCC=1 ./build.sh rootfs notices          # what is served: meow.py + MicroPython, TinyCC + ~/hello.c
```

Needs the Akuma checkout at `../akuma` (a branch with `crates/akuma-kernel-wasm`) and unkernel at `../unkernel`
(branch `akuma-poc`), plus what those build with: Rust nightly (pinned by Akuma's `rust-toolchain.toml`), Zig 0.16
(unkernel's `vendor/toolchain/zig-dl`), curl, Python 3. Both checkouts must be committed (the build refuses dirty
trees unless `ALLOW_DIRTY=1`), because `sources/` is `git archive HEAD` and must match what was built.

The root file system is installed by Alpine's own static `apk` running on the build machine (`--arch aarch64
--root`, no package scripts), so `/lib/apk/db/installed` is real: `apk add`, `apk del` and `apk upgrade` inside the
guest know what is installed. busybox-static provides `/bin/sh` and the applets (a fixed list of symlinks, since
`busybox --install` would need an aarch64 machine), apk-tools-static provides `/sbin/apk`.

## Serving

Any static host works for the page, but `rootfs.tar` (~18 MB) and `akuma.wasm` should be served compressed (gzip/brotli
by the server) and the page needs **WebAssembly memory64**: Chrome/Edge 133+, Firefox 134+; not Safari yet.
No special headers are needed (no SharedArrayBuffer, so no COOP/COEP).

## Networking

The guest's sockets are real at the syscall level (Akuma's socket layer), but a browser cannot open a TCP connection
or send a UDP packet, so the page carries each guest connection over a **WebSocket to a relay** that opens the real
TCP connection (`host.js` `wsNet`), and each DNS query as an HTTP `POST /dns` to the same relay. Without a relay
(`"proxy": null`, the default) the shell works but `apk add` and `curl` fail with "network unreachable".

So: **a static host alone gives no network; you need to run a relay.** `scripts/serve.py` is one
(`/tcp?host=IP&port=N` WebSocket bridge + `/dns`), but it is an **open TCP relay**: anyone who loads the page — or
just knows the URL — can make your server connect anywhere. Before exposing one publicly it needs at least:

- a destination allowlist (e.g. only ports 80/443, only public addresses — never 127.0.0.0/8, 10/8, 172.16/12,
  192.168/16, 169.254/16, ::1, or your own cloud metadata endpoint), or a host allowlist (`dl-cdn.alpinelinux.org`
  and a few demo sites) checked after DNS resolution;
- an `Origin` check (only `https://live.akuma.sh`), per-IP connection and byte limits, idle timeouts;
- TLS in front of it (`wss://`), since a page served over https may not open `ws://`.

What travels through the relay is what the guest sends: `curl https://...` does TLS inside the guest (OpenSSL in the
emulated CPU), so the relay sees only ciphertext. The same holds for `apk`: `/etc/apk/repositories` is
`https://dl-cdn.alpinelinux.org/...` (apk-tools-static has TLS built in and verifies against
`/etc/ssl/certs/ca-certificates.crt` from ca-certificates-bundle), and every package is also signature-checked
against `/etc/apk/keys`. `MIRROR=` in `scripts/mkrootfs.sh` picks another mirror.

There is no relay-free way to get general networking: `fetch()` cannot carry raw TCP and is subject to CORS, so at
most a page could special-case HTTP to hosts that send CORS headers. A relay is required for arbitrary `curl` and
`apk`.
