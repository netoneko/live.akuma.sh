# Notices

What this site serves, the license each part is under, and where its source is. Everything here is free
software; the GPL'd parts are listed with their **corresponding source**, which is served from this site too
(`sources/`) so the binaries and their source always travel together.

The page itself (`index.html`, `config.json`) and its build scripts (`scripts/serve.py`, the relay, too) are BSD-3-Clause, from
<https://github.com/netoneko/live.akuma.sh>; `index.html` is derived from unkernel's `poc/akuma/shell.html` (MIT).

## The kernel module (`akuma.wasm`)

One WebAssembly module, linked from:

- **Akuma** — the kernel (`crates/akuma-kernel-wasm`, `crates/akuma-kernel-wasm-core` and the Akuma crates they use),
  [BSD-2-Clause](licenses/BSD-2-Clause.txt), Copyright (c) 2026 Kirill Maksimov and Akuma contributors. Commit `2633ec1f7e721d6737e011ead82dacc43c4831bf`, <https://github.com/netoneko/akuma>.
- **kwemu** — the AArch64 CPU emulator from unkernel (`src/`, `include/kw_emu.h`), [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt),
  Copyright (c) 2026 Pooya Parsa and unkernel contributors. Commit `2d384911d5d4e05940ba8cef37d5d6c902222d06`, <https://github.com/netoneko/unkernel>.
- The Rust core library (`core`, `alloc`, `compiler_builtins`), MIT OR Apache-2.0, and these crates:

| Crate | License | Repository |
| --- | --- | --- |
| spinning_top v0.3.0 | [MIT](licenses/MIT.txt) OR [Apache-2.0](licenses/Apache-2.0.txt) | https://github.com/rust-osdev/spinning_top |
| lock_api v0.4.14 | [MIT](licenses/MIT.txt) OR [Apache-2.0](licenses/Apache-2.0.txt) | https://github.com/Amanieu/parking_lot |
| scopeguard v1.2.0 | [MIT](licenses/MIT.txt) OR [Apache-2.0](licenses/Apache-2.0.txt) | https://github.com/bluss/scopeguard |
| log v0.4.29 | [MIT](licenses/MIT.txt) OR [Apache-2.0](licenses/Apache-2.0.txt) | https://github.com/rust-lang/log |
| linked_list_allocator v0.10.6 | [Apache-2.0](licenses/Apache-2.0.txt) OR [MIT](licenses/MIT.txt) | https://github.com/phil-opp/linked-list-allocator |
| spinning_top v0.2.5 | [MIT](licenses/MIT.txt) OR [Apache-2.0](licenses/Apache-2.0.txt) | https://github.com/rust-osdev/spinning_top |

Because kwemu is GPL-2.0-or-later, the module as a whole is distributed under [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt).
Its complete corresponding source, with the scripts that build it, is [`sources/akuma-wasm-source-2633ec1f7e72-2d384911d5d4.tar.gz`](sources/akuma-wasm-source-2633ec1f7e72-2d384911d5d4.tar.gz)
(Akuma's crates and kwemu at the commits above; `live.akuma.sh/build.sh` is the build).

## The host and terminal (`host.mjs`, `jit-host.mjs`, `xterm.js`, `addon-fit.js`, `xterm.css`)

- `host.mjs` — this repository's `site/host.mjs`, [BSD-3-Clause](licenses/BSD-3-Clause.txt), Copyright (c) 2026 Kirill Maksimov.
- `jit-host.mjs` — the host half of kwemu's JIT, adapted from unkernel's `test/kwemu-jit-host.mjs`, [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt),
  Copyright (C) 2026 Pooya Parsa and Kirill Maksimov. Its source is the file itself.
- xterm.js 5.5.0 and @xterm/addon-fit 0.10.0, [MIT](licenses/xterm.js-MIT.txt), Copyright (c) 2017-2019 The xterm.js authors, <https://github.com/xtermjs/xterm.js>.

## The root file system (`rootfs.tar`, `busybox.elf`)

Unmodified Alpine Linux 3.24 (aarch64, `main`) packages, installed by `scripts/mkrootfs.sh`; `busybox.elf` is
`/bin/busybox.static` from `busybox-static`. Each package's build recipe is in Alpine's aports at the commit shown;
license texts are under `licenses/`.

| Package | Version | License | Built from (aports) | Source served here |
| --- | --- | --- | --- | --- |
| alpine-baselayout-data | 3.7.2-r1 | [GPL-2.0-only](licenses/GPL-2.0-only.txt) | [main/alpine-baselayout@60a7585bbab2](https://gitlab.alpinelinux.org/alpine/aports/-/tree/60a7585bbab2fa0f762504eb617dbca90216e31f/main/alpine-baselayout) | [aports-alpine-baselayout-60a7585bbab2.tar.gz](sources/alpine/aports-alpine-baselayout-60a7585bbab2.tar.gz) |
| alpine-keys | 2.6-r0 | [MIT](licenses/MIT.txt) | [main/alpine-keys@b9f23becced4](https://gitlab.alpinelinux.org/alpine/aports/-/tree/b9f23becced4d7b3ccc0fa0f28530243ccd314a0/main/alpine-keys) | — |
| alpine-release | 3.24.4-r0 | [MIT](licenses/MIT.txt) | [main/alpine-base@105b835acd99](https://gitlab.alpinelinux.org/alpine/aports/-/tree/105b835acd9971b9770fb61f5a1ddcc133c180dc/main/alpine-base) | — |
| apk-tools-static | 3.0.9-r0 | [GPL-2.0-only](licenses/GPL-2.0-only.txt) | [main/apk-tools@13685e8f2cf1](https://gitlab.alpinelinux.org/alpine/aports/-/tree/13685e8f2cf1c103cbba2fb9efcfcf19f4918df0/main/apk-tools) | [aports-apk-tools-13685e8f2cf1.tar.gz](sources/alpine/aports-apk-tools-13685e8f2cf1.tar.gz), [apk-tools-v3.0.9.tar.gz](sources/alpine/apk-tools-v3.0.9.tar.gz) |
| brotli-libs | 1.2.1-r0 | [MIT](licenses/MIT.txt) | [main/brotli@831335212799](https://gitlab.alpinelinux.org/alpine/aports/-/tree/8313352127992a9d82e2c2024494f6c38a4dffb4/main/brotli) | — |
| busybox-static | 1.37.0-r31 | [GPL-2.0-only](licenses/GPL-2.0-only.txt) | [main/busybox@c3ef5d10e6ef](https://gitlab.alpinelinux.org/alpine/aports/-/tree/c3ef5d10e6ef6528852c51f0564963e2f8c1be19/main/busybox) | [aports-busybox-c3ef5d10e6ef.tar.gz](sources/alpine/aports-busybox-c3ef5d10e6ef.tar.gz), [busybox-1.37.0.tar.bz2](sources/alpine/busybox-1.37.0.tar.bz2) |
| ca-certificates-bundle | 20261020-r0 | [MPL-2.0](licenses/MPL-2.0.txt) AND [MIT](licenses/MIT.txt) | [main/ca-certificates@e78f5987166c](https://gitlab.alpinelinux.org/alpine/aports/-/tree/e78f5987166c6ffbe23f6472e2e8f040298fe2da/main/ca-certificates) | — |
| c-ares | 1.34.9-r0 | [MIT](licenses/MIT.txt) | [main/c-ares@50f178d7a4c3](https://gitlab.alpinelinux.org/alpine/aports/-/tree/50f178d7a4c30ea44b54b7d4731ab58558c38b14/main/c-ares) | — |
| curl | 8.23.0-r0 | [curl](licenses/curl.txt) | [main/curl@c65a7b3f6d6b](https://gitlab.alpinelinux.org/alpine/aports/-/tree/c65a7b3f6d6bc4b3c0a8a6fff759d8fd05a167ce/main/curl) | — |
| libcrypto3 | 3.5.9-r1 | [Apache-2.0](licenses/Apache-2.0.txt) | [main/openssl@0f4c7e8d0f5f](https://gitlab.alpinelinux.org/alpine/aports/-/tree/0f4c7e8d0f5f7cebbdc2156eca4391080b732bf2/main/openssl) | — |
| libcurl | 8.23.0-r0 | [curl](licenses/curl.txt) | [main/curl@c65a7b3f6d6b](https://gitlab.alpinelinux.org/alpine/aports/-/tree/c65a7b3f6d6bc4b3c0a8a6fff759d8fd05a167ce/main/curl) | — |
| libidn2 | 2.3.8-r0 | [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt) OR [LGPL-3.0-or-later](licenses/LGPL-3.0-or-later.txt) | [main/libidn2@8240e09aa2fd](https://gitlab.alpinelinux.org/alpine/aports/-/tree/8240e09aa2fdd8f9979b2016be082273965aff0c/main/libidn2) | [aports-libidn2-8240e09aa2fd.tar.gz](sources/alpine/aports-libidn2-8240e09aa2fd.tar.gz), [libidn2-2.3.8.tar.gz](sources/alpine/libidn2-2.3.8.tar.gz) |
| libpsl | 0.21.5-r3 | [MIT](licenses/MIT.txt) | [main/libpsl@6bd45b53fb31](https://gitlab.alpinelinux.org/alpine/aports/-/tree/6bd45b53fb316dc01bda59f5feaf1e127eb64f22/main/libpsl) | — |
| libssl3 | 3.5.9-r1 | [Apache-2.0](licenses/Apache-2.0.txt) | [main/openssl@0f4c7e8d0f5f](https://gitlab.alpinelinux.org/alpine/aports/-/tree/0f4c7e8d0f5f7cebbdc2156eca4391080b732bf2/main/openssl) | — |
| libunistring | 1.4.2-r0 | [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt) OR [LGPL-3.0-or-later](licenses/LGPL-3.0-or-later.txt) | [main/libunistring@30d9f1934038](https://gitlab.alpinelinux.org/alpine/aports/-/tree/30d9f19340385b2cd16eaf1cc6a9a8b30c4afe1c/main/libunistring) | [aports-libunistring-30d9f1934038.tar.gz](sources/alpine/aports-libunistring-30d9f1934038.tar.gz), [libunistring-1.4.2.tar.xz](sources/alpine/libunistring-1.4.2.tar.xz) |
| musl | 1.2.6-r3 | [MIT](licenses/MIT.txt) | [main/musl@8f79d39391b4](https://gitlab.alpinelinux.org/alpine/aports/-/tree/8f79d39391b46d6dbf1800fb68b8212a21d5ee2e/main/musl) | — |
| nghttp2-libs | 1.70.0-r0 | [MIT](licenses/MIT.txt) | [main/nghttp2@d5a34efc88bb](https://gitlab.alpinelinux.org/alpine/aports/-/tree/d5a34efc88bbe8d18737fda28125071c4aef8517/main/nghttp2) | — |
| zlib | 1.4-r0 | [Zlib](licenses/Zlib.txt) | [main/zlib@bdf501c870a9](https://gitlab.alpinelinux.org/alpine/aports/-/tree/bdf501c870a92a05c097857401f69c48c4810384/main/zlib) | — |
| zstd-libs | 1.6.0-r1 | [BSD-3-Clause](licenses/BSD-3-Clause.txt) OR [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt) | [main/zstd@8875de0237da](https://gitlab.alpinelinux.org/alpine/aports/-/tree/8875de0237da8c118a74218f07ab60adf722e419/main/zstd) | [aports-zstd-8875de0237da.tar.gz](sources/alpine/aports-zstd-8875de0237da.tar.gz), [zstd-1.6.0.tar.gz](sources/alpine/zstd-1.6.0.tar.gz) |

Packages whose license is not copyleft link to their recipe only; their upstream source is named in the recipe's
`source=` line. `ca-certificates-bundle` is MPL-2.0: its source is the aports recipe and Mozilla's NSS certificate data.

## Licenses

[Apache-2.0](licenses/Apache-2.0.txt) · [BSD-2-Clause](licenses/BSD-2-Clause.txt) · [BSD-3-Clause](licenses/BSD-3-Clause.txt) · [GPL-2.0-only](licenses/GPL-2.0-only.txt) · [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt) · [GPL-3.0-only](licenses/GPL-3.0-only.txt) · [LGPL-3.0-or-later](licenses/LGPL-3.0-or-later.txt) · [MIT](licenses/MIT.txt) · [MPL-2.0](licenses/MPL-2.0.txt) · [Zlib](licenses/Zlib.txt) · [curl](licenses/curl.txt)
