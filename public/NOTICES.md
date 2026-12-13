# Notices

What this site serves, the license each part is under, and where its source is. Everything here is free
software; the GPL'd parts are listed with their **corresponding source**, which is served from this site too
(`sources/`) so the binaries and their source always travel together.

The page itself (`index.html`, `config.json`) and its build scripts (`scripts/serve.py`, the relay, too) are BSD-3-Clause, from
<https://github.com/netoneko/live.akuma.sh>; `index.html` is derived from unkernel's `poc/akuma/shell.html` (MIT).

## The kernel module (`akuma.wasm`)

One WebAssembly module, linked from:

- **Akuma** — the kernel (`crates/akuma-kernel-wasm`, `crates/akuma-kernel-wasm-core` and the Akuma crates they use),
  [BSD-2-Clause](licenses/BSD-2-Clause.txt), Copyright (c) 2026 Kirill Maksimov and Akuma contributors. Commit `098e8fb6e2a8590c3d3dc6bb9a4bb42e8043292e`, <https://github.com/netoneko/akuma>.
- **kwemu** — the AArch64 CPU emulator from unkernel (`src/`, `include/kw_emu.h`), [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt),
  Copyright (c) 2026 Pooya Parsa and unkernel contributors. Commit `1c95bdd6d58cd1cb049d5e68fa9d1814546a21cb`, <https://github.com/netoneko/unkernel>.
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
Its complete corresponding source, with the scripts that build it, is [`sources/akuma-wasm-source-098e8fb6e2a8-1c95bdd6d58c.tar.gz`](sources/akuma-wasm-source-098e8fb6e2a8-1c95bdd6d58c.tar.gz)
(Akuma's crates and kwemu at the commits above; `live.akuma.sh/build.sh` is the build).

## The host and terminal (`host.js`, `jit-host.js`, `xterm.js`, `addon-fit.js`, `xterm.css`)

- `host.js` — this repository's `site/host.js`, [BSD-3-Clause](licenses/BSD-3-Clause.txt), Copyright (c) 2026 Kirill Maksimov.
- `jit-host.js` — the host half of kwemu's JIT, adapted from unkernel's `test/kwemu-jit-host.js`, [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt),
  Copyright (C) 2026 Pooya Parsa and Kirill Maksimov. Its source is the file itself.
- xterm.js 5.5.0 and @xterm/addon-fit 0.10.0, [MIT](licenses/xterm.js-MIT.txt), Copyright (c) 2017-2019 The xterm.js authors, <https://github.com/xtermjs/xterm.js>.

## The root file system (`rootfs.tar`, `busybox.elf`)

Unmodified Alpine Linux 3.25 (aarch64, `main` and `community`) packages, installed by `scripts/mkrootfs.sh`; `busybox.elf` is
`/bin/busybox.static` from `busybox-static`. Each package's build recipe is in Alpine's aports at the commit shown;
license texts are under `licenses/`.

| Package | Version | License | Built from (aports) | Source served here |
| --- | --- | --- | --- | --- |
| alpine-baselayout-data | 3.8.0-r0 | [GPL-2.0-only](licenses/GPL-2.0-only.txt) | [main/alpine-baselayout@5b1304f9d08f](https://gitlab.alpinelinux.org/alpine/aports/-/tree/5b1304f9d08f9bd7f8780f7d0cf47f99518b6a65/main/alpine-baselayout) | [aports-alpine-baselayout-5b1304f9d08f.tar.gz](sources/alpine/aports-alpine-baselayout-5b1304f9d08f.tar.gz), [protocols-6.4](sources/alpine/protocols-6.4), [services-6.4](sources/alpine/services-6.4) |
| alpine-keys | 2.6-r0 | [MIT](licenses/MIT.txt) | [main/alpine-keys@b9f23becced4](https://gitlab.alpinelinux.org/alpine/aports/-/tree/b9f23becced4d7b3ccc0fa0f28530243ccd314a0/main/alpine-keys) | — |
| alpine-release | 3.25.0-r0 | [MIT](licenses/MIT.txt) | [main/alpine-base@9ab452d70bdd](https://gitlab.alpinelinux.org/alpine/aports/-/tree/9ab452d70bdd82da9bb573e02c95d5ef0ba45892/main/alpine-base) | — |
| apk-tools-static | 3.0.12-r0 | [GPL-2.0-only](licenses/GPL-2.0-only.txt) | [main/apk-tools@74d7fe088390](https://gitlab.alpinelinux.org/alpine/aports/-/tree/74d7fe0883904788d06129b5afcdb6fc6e7a33ea/main/apk-tools) | [aports-apk-tools-74d7fe088390.tar.gz](sources/alpine/aports-apk-tools-74d7fe088390.tar.gz), [apk-tools-v3.0.12.tar.gz](sources/alpine/apk-tools-v3.0.12.tar.gz) |
| brotli-libs | 1.2.1-r0 | [MIT](licenses/MIT.txt) | [main/brotli@e3aa9d35acbc](https://gitlab.alpinelinux.org/alpine/aports/-/tree/e3aa9d35acbcb4c1f595629ed44299f586ccca59/main/brotli) | — |
| busybox-static | 1.38.0-r9 | [GPL-2.0-only](licenses/GPL-2.0-only.txt) | [main/busybox@670c4c332e98](https://gitlab.alpinelinux.org/alpine/aports/-/tree/670c4c332e98ff2e88db95867c088c82161d1cf5/main/busybox) | [aports-busybox-670c4c332e98.tar.gz](sources/alpine/aports-busybox-670c4c332e98.tar.gz), [busybox-1.38.0.tar.bz2](sources/alpine/busybox-1.38.0.tar.bz2) |
| ca-certificates-bundle | 20261020-r0 | [MPL-2.0](licenses/MPL-2.0.txt) AND [MIT](licenses/MIT.txt) | [main/ca-certificates@1c5642bff0a8](https://gitlab.alpinelinux.org/alpine/aports/-/tree/1c5642bff0a86736a8ae3a78f13977867add64ff/main/ca-certificates) | — |
| c-ares | 1.34.9-r0 | [MIT](licenses/MIT.txt) | [main/c-ares@863067b6a039](https://gitlab.alpinelinux.org/alpine/aports/-/tree/863067b6a03960f8a8c52f4b8f668f71601ea706/main/c-ares) | — |
| curl | 8.23.0-r0 | [curl](licenses/curl.txt) | [main/curl@b92ab102bb2a](https://gitlab.alpinelinux.org/alpine/aports/-/tree/b92ab102bb2a752ea3f69911889ebd462b801121/main/curl) | — |
| libcrypto3 | 3.5.10-r0 | [Apache-2.0](licenses/Apache-2.0.txt) | [main/openssl@50ad5d792191](https://gitlab.alpinelinux.org/alpine/aports/-/tree/50ad5d792191f346db948d0ca6614c561e3d3b4b/main/openssl) | — |
| libcurl | 8.23.0-r0 | [curl](licenses/curl.txt) | [main/curl@b92ab102bb2a](https://gitlab.alpinelinux.org/alpine/aports/-/tree/b92ab102bb2a752ea3f69911889ebd462b801121/main/curl) | — |
| libidn2 | 2.3.8-r0 | [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt) OR [LGPL-3.0-or-later](licenses/LGPL-3.0-or-later.txt) | [main/libidn2@8240e09aa2fd](https://gitlab.alpinelinux.org/alpine/aports/-/tree/8240e09aa2fdd8f9979b2016be082273965aff0c/main/libidn2) | [aports-libidn2-8240e09aa2fd.tar.gz](sources/alpine/aports-libidn2-8240e09aa2fd.tar.gz), [libidn2-2.3.8.tar.gz](sources/alpine/libidn2-2.3.8.tar.gz) |
| libpsl | 0.21.5-r3 | [MIT](licenses/MIT.txt) | [main/libpsl@6bd45b53fb31](https://gitlab.alpinelinux.org/alpine/aports/-/tree/6bd45b53fb316dc01bda59f5feaf1e127eb64f22/main/libpsl) | — |
| libssl3 | 3.5.10-r0 | [Apache-2.0](licenses/Apache-2.0.txt) | [main/openssl@50ad5d792191](https://gitlab.alpinelinux.org/alpine/aports/-/tree/50ad5d792191f346db948d0ca6614c561e3d3b4b/main/openssl) | — |
| libunistring | 1.4.2-r0 | [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt) OR [LGPL-3.0-or-later](licenses/LGPL-3.0-or-later.txt) | [main/libunistring@30d9f1934038](https://gitlab.alpinelinux.org/alpine/aports/-/tree/30d9f19340385b2cd16eaf1cc6a9a8b30c4afe1c/main/libunistring) | [aports-libunistring-30d9f1934038.tar.gz](sources/alpine/aports-libunistring-30d9f1934038.tar.gz), [libunistring-1.4.2.tar.xz](sources/alpine/libunistring-1.4.2.tar.xz) |
| musl | 1.2.6-r7 | [MIT](licenses/MIT.txt) | [main/musl@68e3a21a1aa6](https://gitlab.alpinelinux.org/alpine/aports/-/tree/68e3a21a1aa6cc7d2b493f6dcf2e3489d85bccac/main/musl) | — |
| musl-dev | 1.2.6-r7 | [MIT](licenses/MIT.txt) | [main/musl@68e3a21a1aa6](https://gitlab.alpinelinux.org/alpine/aports/-/tree/68e3a21a1aa6cc7d2b493f6dcf2e3489d85bccac/main/musl) | — |
| nghttp2-libs | 1.71.0-r0 | [MIT](licenses/MIT.txt) | [main/nghttp2@f1de02360edd](https://gitlab.alpinelinux.org/alpine/aports/-/tree/f1de02360edd4c640f0661262a930f4cad6c2c2f/main/nghttp2) | — |
| pkgconf | 3.0.11-r0 | [ISC](licenses/ISC.txt) | [main/pkgconf@6de79cdf1414](https://gitlab.alpinelinux.org/alpine/aports/-/tree/6de79cdf14142580a42903059dc55f32fcec8ece/main/pkgconf) | — |
| tcc | 0.9.27_git20260714-r1 | [LGPL-2.1-or-later](licenses/LGPL-2.1-or-later.txt) | [community/tcc@7d28fa03ec6e](https://gitlab.alpinelinux.org/alpine/aports/-/tree/7d28fa03ec6ea53097d6035da0db66a9a9015b31/community/tcc) | [aports-tcc-7d28fa03ec6e.tar.gz](sources/alpine/aports-tcc-7d28fa03ec6e.tar.gz), [tcc-0.9.27_git20260714.tar.gz](sources/alpine/tcc-0.9.27_git20260714.tar.gz) |
| tcc-dev | 0.9.27_git20260714-r1 | [LGPL-2.1-or-later](licenses/LGPL-2.1-or-later.txt) | [community/tcc@7d28fa03ec6e](https://gitlab.alpinelinux.org/alpine/aports/-/tree/7d28fa03ec6ea53097d6035da0db66a9a9015b31/community/tcc) | [aports-tcc-7d28fa03ec6e.tar.gz](sources/alpine/aports-tcc-7d28fa03ec6e.tar.gz), [tcc-0.9.27_git20260714.tar.gz](sources/alpine/tcc-0.9.27_git20260714.tar.gz) |
| tcc-libs | 0.9.27_git20260714-r1 | [LGPL-2.1-or-later](licenses/LGPL-2.1-or-later.txt) | [community/tcc@7d28fa03ec6e](https://gitlab.alpinelinux.org/alpine/aports/-/tree/7d28fa03ec6ea53097d6035da0db66a9a9015b31/community/tcc) | [aports-tcc-7d28fa03ec6e.tar.gz](sources/alpine/aports-tcc-7d28fa03ec6e.tar.gz), [tcc-0.9.27_git20260714.tar.gz](sources/alpine/tcc-0.9.27_git20260714.tar.gz) |
| tcc-libs-static | 0.9.27_git20260714-r1 | [LGPL-2.1-or-later](licenses/LGPL-2.1-or-later.txt) | [community/tcc@7d28fa03ec6e](https://gitlab.alpinelinux.org/alpine/aports/-/tree/7d28fa03ec6ea53097d6035da0db66a9a9015b31/community/tcc) | [aports-tcc-7d28fa03ec6e.tar.gz](sources/alpine/aports-tcc-7d28fa03ec6e.tar.gz), [tcc-0.9.27_git20260714.tar.gz](sources/alpine/tcc-0.9.27_git20260714.tar.gz) |
| zlib | 1.4-r0 | [Zlib](licenses/Zlib.txt) | [main/zlib@b2950bb0ed4b](https://gitlab.alpinelinux.org/alpine/aports/-/tree/b2950bb0ed4be3c96c018350a4d1848316bf211c/main/zlib) | — |
| zstd-libs | 1.6.0-r1 | [BSD-3-Clause](licenses/BSD-3-Clause.txt) OR [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt) | [main/zstd@feb6f46f38c5](https://gitlab.alpinelinux.org/alpine/aports/-/tree/feb6f46f38c5a25cb9b9cebb594733e9edea6be1/main/zstd) | [aports-zstd-feb6f46f38c5.tar.gz](sources/alpine/aports-zstd-feb6f46f38c5.tar.gz), [zstd-1.6.0.tar.gz](sources/alpine/zstd-1.6.0.tar.gz) |

Packages whose license is not copyleft link to their recipe only; their upstream source is named in the recipe's
`source=` line. `ca-certificates-bundle` is MPL-2.0: its source is the aports recipe and Mozilla's NSS certificate data.

## meow.py and its MicroPython (in `rootfs.tar`, `/root/meow.py`)

Built by `scripts/mkmeow.sh` (MicroPython's unix port, static aarch64 musl, cross-built with zig) and added to the
root file system above. MicroPython's own license text: [MicroPython-MIT](licenses/MicroPython-MIT.txt);
micropython-lib's: [micropython-lib](licenses/micropython-lib.txt).

| Component | Version | License | Source | Copyright |
| --- | --- | --- | --- | --- |
| MicroPython (unix port, /root/meow.py/venv-micropython/bin/micropython) | v1.29.0 | [MIT](licenses/MIT.txt) | <https://github.com/micropython/micropython/tree/0fd6c573ea815774668bbb16b8e197c8822368b2> | Copyright (c) 2013-2026 Damien P. George and MicroPython contributors |
| Mbed TLS (linked into MicroPython) | 0bebf8b | [Apache-2.0](licenses/Apache-2.0.txt) OR [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt) | <https://github.com/Mbed-TLS/mbedtls/tree/0bebf8b> | Copyright The Mbed TLS Contributors |
| micropython-lib requests, unittest (venv-micropython/lib) | ee4bb8ff139e | [MIT](licenses/MIT.txt) | <https://github.com/micropython/micropython-lib/tree/ee4bb8ff139e24c42b739935fbd8ec7c4d061e02> | Copyright (c) 2013-2026 micropython-lib contributors |
| meow.py (/root/meow.py) | 1921ad502db8 | [BSD-2-Clause](licenses/BSD-2-Clause.txt) | <https://github.com/netoneko/meow.py/tree/1921ad502db8fa97d411ee790d991fe6da75b385> | Copyright (c) 2026 Kirill Maksimov |

Mbed TLS is used under Apache-2.0; nothing GPL-only is linked into the interpreter.

## Licenses

[Apache-2.0](licenses/Apache-2.0.txt) · [BSD-2-Clause](licenses/BSD-2-Clause.txt) · [BSD-3-Clause](licenses/BSD-3-Clause.txt) · [GPL-2.0-only](licenses/GPL-2.0-only.txt) · [GPL-2.0-or-later](licenses/GPL-2.0-or-later.txt) · [GPL-3.0-only](licenses/GPL-3.0-only.txt) · [ISC](licenses/ISC.txt) · [LGPL-2.1-or-later](licenses/LGPL-2.1-or-later.txt) · [LGPL-3.0-or-later](licenses/LGPL-3.0-or-later.txt) · [MIT](licenses/MIT.txt) · [MPL-2.0](licenses/MPL-2.0.txt) · [Zlib](licenses/Zlib.txt) · [curl](licenses/curl.txt)
