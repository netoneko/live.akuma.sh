#!/usr/bin/env bash
# SPDX-License-Identifier: BSD-3-Clause
#
# Build the live demo into public/: the Akuma kernel for wasm64 (with unkernel's kwemu CPU linked in), the page, the
# root file system (Alpine aarch64: busybox, apk, curl) and the notices + corresponding source the licenses ask for.
# public/ is then a static site: serve it from any web server (see README.md for networking).
#
#   ./build.sh [all]      everything below, in order
#   ./build.sh kernel     akuma.wasm, xterm.js (runs unkernel's poc/akuma/build.sh, which takes site/*.js and run-node.mjs from here)
#   ./build.sh rootfs     rootfs.tar, busybox.elf (scripts/mkrootfs.sh; extra packages: PACKAGES="vim git";
#                         MEOW=1 adds /root/meow.py with its MicroPython, scripts/mkmeow.sh, MEOW_REF picks the commit;
#                         TCC=1 adds Alpine's tcc, tcc-libs-static and musl-dev (community) and /root/hello.c;
#                         also rootfs.tar.gz, which nginx serves compressed and the page downloads)
#   ./build.sh site       index.html, host.js, jit-host.js, run-node.mjs, run.sh, config.json (PROXY=wss://host/tcp sets the relay the page uses)
#   ./build.sh notices    NOTICES.md, licenses/, sources/ (needs kernel and rootfs built first)
#   ./build.sh check      boot public/ in headless Chrome and run a script in the shell
#
# Environment: AKUMA (default ../akuma), UNKERNEL (default ../unkernel), OUT (scratch, default .build),
# ALLOW_DIRTY=1 to build from checkouts with uncommitted changes (the published source would then not match).
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
akuma="$(cd "${AKUMA:-$here/../akuma}" && pwd)"
unkernel="$(cd "${UNKERNEL:-$here/../unkernel}" && pwd)"
out="$(mkdir -p "${OUT:-$here/.build}" && cd "${OUT:-$here/.build}" && pwd)"
pub="$here/public"
poc="$out/poc"

rev() { git -C "$1" rev-parse HEAD; }
clean_or_die() {
	# The source served in sources/ is `git archive HEAD`, so a build from a dirty tree would not match it.
	if [ -n "$(git -C "$1" status --porcelain --untracked-files=no -- "${@:2}")" ] && [ "${ALLOW_DIRTY:-0}" != 1 ]; then
		echo "$1 has uncommitted changes in ${*:2}; commit them or set ALLOW_DIRTY=1" >&2
		exit 1
	fi
}

kernel() {
	clean_or_die "$akuma" crates Cargo.toml Cargo.lock rust-toolchain.toml
	clean_or_die "$unkernel" src include build.zig build.zig.zon poc/akuma
	mkdir -p "$pub"
	LIVE="$here" OUT="$poc" "$unkernel/poc/akuma/build.sh" --akuma "$akuma" build
	cp "$poc/site/akuma.wasm" "$poc/site/xterm.js" "$poc/site/xterm.css" "$poc/site/addon-fit.js" "$pub/"
	cp "$poc/dl/xterm/package/LICENSE" "$out/xterm.LICENSE"
	# The crates linked into the module, for NOTICES.
	(cd "$akuma" && cargo tree -p akuma-kernel-wasm --target wasm64-unknown-unknown -e normal --prefix none \
		--format $'{p}\t{l}\t{r}') >"$out/crates.tsv"
	# The module's corresponding source: Akuma's workspace manifests and the crates it links, kwemu and the PoC host
	# from unkernel, and this repository's build scripts, at the commits built.
	local a u name paths
	a=$(rev "$akuma") u=$(rev "$unkernel")
	name="akuma-wasm-source-${a:0:12}-${u:0:12}.tar"
	mapfile -t paths < <(cd "$akuma" && cargo tree -p akuma-kernel-wasm --target wasm64-unknown-unknown -e normal,build \
		--prefix none --format '{p}' | grep -o "($akuma/[^)]*)" | tr -d '()' | sed "s|^$akuma/||" | sort -u)
	git -C "$akuma" archive --prefix=akuma/ -o "$out/src-akuma.tar" HEAD \
		Cargo.toml Cargo.lock rust-toolchain.toml LICENSE .cargo "${paths[@]}"
	git -C "$unkernel" archive --prefix=unkernel/ -o "$out/src-unkernel.tar" HEAD \
		src include build.zig build.zig.zon poc/akuma LICENSE LICENSE-MIT
	tar --format=ustar -cf "$out/src-live.tar" --transform 's|^|live.akuma.sh/|' -C "$here" build.sh scripts site LICENSE README.md
	cp "$out/src-akuma.tar" "$out/$name"
	tar -Af "$out/$name" "$out/src-unkernel.tar"
	tar -Af "$out/$name" "$out/src-live.tar"
	rm -rf "$pub/sources/akuma-wasm-source-"*
	mkdir -p "$pub/sources"
	gzip -9n <"$out/$name" >"$pub/sources/$name.gz"
	printf '{\n  "akuma": "%s",\n  "unkernel": "%s",\n  "built": "%s",\n  "source": "sources/%s.gz"\n}\n' \
		"$a" "$u" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$name" >"$pub/version.json"
}

rootfs() {
	mkdir -p "$pub"
	local tcc=() community=${COMMUNITY:-0}
	# TCC=1: Alpine's TinyCC with musl's headers and static libc (community), and /root/hello.c to try it on.
	if [ "${TCC:-0}" = 1 ]; then tcc=(tcc tcc-libs-static musl-dev) community=1; fi
	# shellcheck disable=SC2086
	COMMUNITY=$community "$here/scripts/mkrootfs.sh" "$out/rootfs" "$out/rootfs.tar" ${PACKAGES:-} "${tcc[@]}"
	if [ "${TCC:-0}" = 1 ]; then
		mkdir -p "$out/tcc/root"
		printf '#include <stdio.h>\n\nint main(void) {\n    puts("Hello from C, compiled on Akuma!");\n    return 0;\n}\n' \
			>"$out/tcc/root/hello.c"
		tar --format=ustar --owner=0 --group=0 --numeric-owner -rf "$out/rootfs.tar" -C "$out/tcc" ./root/hello.c
	fi
	rm -f "$out/rootfs.meow"
	if [ "${MEOW:-0}" = 1 ]; then
		"$here/scripts/mkmeow.sh" "$out/meow"
		tar --format=ustar --owner=0 --group=0 -rf "$out/rootfs.tar" -C "$out/meow/overlay" ./root/meow.py ./usr/bin/micropython
		touch "$out/rootfs.meow" # notices lists the layer only when the served rootfs has it
	fi
	# The page fetches rootfs.tar.gz and inflates it in the browser (a third of the bytes); rootfs.tar stays for
	# run-node.mjs and browsers without DecompressionStream.
	gzip -9n <"$out/rootfs.tar" >"$out/rootfs.tar.gz"
	cp "$out/rootfs.tar" "$out/rootfs.tar.gz" "$out/busybox.elf" "$pub/"
}

site() {
	mkdir -p "$pub"
	cp "$here/site/index.html" "$here/site/host.js" "$here/site/jit-host.js" "$here/site/package.json" "$here/site/run-node.mjs" "$here/site/run.sh" "$pub/"
	if [ -n "${PROXY:-}" ]; then
		printf '{ "proxy": "%s" }\n' "$PROXY" >"$pub/config.json"
	elif [ ! -f "$pub/config.json" ]; then
		echo '{ "proxy": null }' >"$pub/config.json"
	fi
}

notices() {
	[ -f "$pub/version.json" ] && [ -f "$out/rootfs.packages" ] || { echo "build kernel and rootfs first" >&2; exit 1; }
	local src alpine meow=()
	if [ -f "$out/rootfs.meow" ]; then
		meow=(--components "$out/meow/components.tsv" --extra-license "MicroPython-MIT=$out/meow/micropython-LICENSE.txt"
			--extra-license "micropython-lib=$out/meow/micropython-lib-LICENSE.txt")
	fi
	src=$(grep -o '"source": "[^"]*"' "$pub/version.json" | cut -d'"' -f4)
	alpine=$(awk -F'\t' '$1 == "alpine-release" { split($2, v, "."); print v[1] "." v[2] }' "$out/rootfs.packages")
	rm -rf "$pub/licenses" "$pub/sources/alpine"
	"$here/scripts/notices.py" "$pub" --packages "$out/rootfs.packages" --crates "$out/crates.tsv" \
		--akuma "$(grep -o '"akuma": "[^"]*"' "$pub/version.json" | cut -d'"' -f4)" \
		--unkernel "$(grep -o '"unkernel": "[^"]*"' "$pub/version.json" | cut -d'"' -f4)" \
		--kernel-source "$src" --alpine "${alpine:-3.24}" --cache "$out/notices-cache" \
		--extra-license "GPL-2.0-or-later=$unkernel/LICENSE" --extra-license "BSD-2-Clause=$akuma/LICENSE" \
		--extra-license "BSD-3-Clause=$here/LICENSE" "${meow[@]}"
	# xterm.js and unkernel's MIT notices verbatim (the MIT text asks for the copyright line itself to travel).
	cp "$out/xterm.LICENSE" "$pub/licenses/xterm.js-MIT.txt"
	cp "$unkernel/LICENSE-MIT" "$pub/licenses/unkernel-MIT.txt"
}

# Boots the built site in headless Chrome from file:// (unkernel's run-chrome.py) and checks the shell answers.
check() {
	local log
	log="$(mktemp)"
	set +e
	"$unkernel/poc/akuma/run-chrome.py" "$pub" --page index.html --rootfs rootfs.tar \
		--keys 'cat /etc/alpine-release\napk info 2>/dev/null | wc -l\ncurl --version | head -1\nexit 3' >"$log" 2>&1
	local got=$?
	set -e
	cat "$log"
	rm -f "$log"
	[ "$got" = 3 ] || { echo "check: the shell exited $got (want 3)" >&2; exit 1; }
}

# Each step named, in the order given (`./build.sh rootfs notices`); none means all.
[ $# -gt 0 ] || set -- all
for step in "$@"; do
	case "$step" in
	all) kernel; rootfs; site; notices; du -sh "$pub" ;;
	kernel | rootfs | site | notices | check) "$step" ;;
	*) sed -n 4,17p "$0" >&2; exit 2 ;;
	esac
done
