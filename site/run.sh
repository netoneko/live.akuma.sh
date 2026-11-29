#!/bin/sh
# SPDX-License-Identifier: BSD-3-Clause
# Copyright (c) 2026, Kirill Maksimov
#
# Akuma in your terminal, under Node, with real networking:
#
#   curl -fsSL https://live.akuma.sh/run.sh | sh
#   curl -fsSL https://live.akuma.sh/run.sh | sh -s -- --sh 'apk add jq && jq --version'
#
# Downloads the kernel (akuma.wasm), the JS host and the Alpine root file system (~25 MB, once; again only when the
# site publishes a new build) into ~/.cache/akuma-live, then runs an interactive shell on this terminal. Arguments
# after `--` go to run-node.mjs instead (`--sh CMD`, `--net none`, ...). Needs Node 24 or newer and curl.
#
# Unlike the page, the guest's sockets here are this machine's own: `apk add` and `curl` reach the internet directly,
# no relay involved. Licenses and sources: https://live.akuma.sh/NOTICES.md
#
# Environment: AKUMA_LIVE (default https://live.akuma.sh), AKUMA_DIR (default ${XDG_CACHE_HOME:-~/.cache}/akuma-live).
set -eu

base=${AKUMA_LIVE:-https://live.akuma.sh}
dir=${AKUMA_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/akuma-live}
files="akuma.wasm busybox.elf rootfs.tar host.js jit-host.js package.json run-node.mjs"

say() { printf '%s\n' "akuma: $*" >&2; }
command -v node >/dev/null 2>&1 || { say "needs Node.js 24 or newer (https://nodejs.org)"; exit 1; }
major=$(node -p 'process.versions.node.split(".")[0]')
[ "$major" -ge 24 ] || { say "needs Node.js 24 or newer for WebAssembly memory64 (this is $(node --version))"; exit 1; }
command -v curl >/dev/null 2>&1 || { say "needs curl"; exit 1; }

mkdir -p "$dir"
# version.json names the build; a different one (or a missing file) means download everything again.
remote=$(curl -fsSL "$base/version.json") || { say "cannot reach $base"; exit 1; }
if [ "$remote" != "$(cat "$dir/version.json" 2>/dev/null || true)" ] || ! (cd "$dir" && ls $files >/dev/null 2>&1); then
	say "downloading the kernel and root file system from $base ..."
	for f in $files; do
		curl -fSL --progress-bar --compressed -o "$dir/$f.part" "$base/$f"
		mv "$dir/$f.part" "$dir/$f"
	done
	printf '%s' "$remote" >"$dir/version.json"
fi

if [ $# -gt 0 ]; then
	exec node "$dir/run-node.mjs" --site "$dir" "$@"
fi
# Piped into sh, stdin is this script: the shell's keyboard is the terminal itself.
if [ -t 0 ]; then
	exec node "$dir/run-node.mjs" --site "$dir" --shell
elif [ -r /dev/tty ] && (: </dev/tty) 2>/dev/null; then
	exec node "$dir/run-node.mjs" --site "$dir" --shell </dev/tty
else
	say "no terminal to run the shell on; pass a command instead: sh -s -- --sh 'uname -a'"
	exit 1
fi
