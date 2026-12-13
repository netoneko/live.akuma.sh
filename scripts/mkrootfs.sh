#!/usr/bin/env bash
# SPDX-License-Identifier: BSD-3-Clause
#
# The root file system the live page boots: an Alpine (aarch64) root with busybox, apk and curl, installed by
# Alpine's own apk running on this machine (`--arch aarch64 --root`, no package scripts), so /lib/apk/db/installed
# is real and `apk add` / `apk upgrade` inside the guest see what is there.
#
#   scripts/mkrootfs.sh STAGE_DIR OUT.tar [PACKAGE...]
#
# PACKAGE... are added to the default set (busybox-static apk-tools-static curl ca-certificates-bundle alpine-keys
# alpine-baselayout-data alpine-release). Environment: ALPINE (default latest-stable), MIRROR (default
# https://dl-cdn.alpinelinux.org/alpine), CACHE (downloads, default STAGE_DIR.cache), COMMUNITY=1 (also Alpine's
# community repository, for the build and in the guest's /etc/apk/repositories: tcc is there).
#
# Side outputs, next to OUT.tar: OUT.packages (name version license origin commit, one per line: what NOTICES is built
# from) and the static busybox the page starts as init (busybox.elf).
set -euo pipefail

[ $# -ge 2 ] || { sed -n 4,15p "$0" >&2; exit 2; }
stage=$(realpath -m "$1") out=$(realpath -m "$2")
shift 2
alpine=${ALPINE:-latest-stable}
mirror=${MIRROR:-https://dl-cdn.alpinelinux.org/alpine}
cache=$(realpath -m "${CACHE:-$stage.cache}")
repo="$mirror/$alpine/main"
pkgs=(alpine-baselayout-data alpine-release alpine-keys busybox-static apk-tools-static curl ca-certificates-bundle "$@")

mkdir -p "$cache/apk"

# Alpine's static apk for this machine, and its signing keys (alpine-keys carries every arch's keys).
hostarch=$(uname -m)
if [ ! -x "$cache/apk.host" ] || [ ! -d "$cache/keys" ]; then
	index=$(curl -sSfL "$repo/$hostarch/")
	ap=$(grep -o 'apk-tools-static-[0-9][^"]*\.apk' <<<"$index" | head -1)
	ky=$(grep -o 'alpine-keys-[0-9][^"]*\.apk' <<<"$index" | head -1)
	rm -rf "$cache/x" && mkdir -p "$cache/x"
	curl -sSfL "$repo/$hostarch/$ap" | tar -xzi -C "$cache/x" 2>/dev/null
	curl -sSfL "$repo/$hostarch/$ky" | tar -xzi -C "$cache/x" 2>/dev/null
	cp "$cache/x/sbin/apk.static" "$cache/apk.host"
	rm -rf "$cache/keys" && cp -rL "$cache/x/usr/share/apk/keys/aarch64" "$cache/keys"
	rm -rf "$cache/x"
fi

rm -rf "$stage"
mkdir -p "$stage/etc/apk"
cp -r "$cache/keys" "$stage/etc/apk/keys"
echo "$repo" >"$stage/etc/apk/repositories"
[ "${COMMUNITY:-0}" = 1 ] && echo "$mirror/$alpine/community" >>"$stage/etc/apk/repositories"
# Package scripts would run aarch64 binaries on this machine; what they would have done is below instead.
"$cache/apk.host" --arch aarch64 --root "$stage" --repositories-file "$stage/etc/apk/repositories" \
	--cache-dir "$cache/apk" --initdb --usermode --update-cache --no-scripts --quiet \
	add "${pkgs[@]}"

# What busybox-static's and apk-tools-static's post-install would leave: a busybox and an apk on PATH. The applet
# list is fixed (busybox --install needs an aarch64 machine); anything else is `busybox NAME`.
ln -sf busybox.static "$stage/bin/busybox"
ln -sf apk.static "$stage/sbin/apk"
for t in sh ash tty stty clear reset ls cat cp mv rm mkdir rmdir echo grep egrep fgrep sed awk head tail wc sort uniq \
	tr cut date sleep ps kill killall env true false test '[' '[[' expr uname id pwd touch chmod chown chgrp ln df du \
	find xargs tar gzip gunzip zcat bzip2 bunzip2 xz unxz wget nc nslookup hexdump od xxd diff cmp basename dirname tee \
	which printf stat readlink realpath vi less more yes seq free uptime whoami hostname time timeout md5sum sha1sum \
	sha256sum sha512sum base64 mktemp sync nohup nproc dmesg mount umount watch install patch strings top; do
	[ -e "$stage/bin/$t" ] || [ -e "$stage/usr/bin/$t" ] || ln -s busybox "$stage/bin/$t"
done

# The kernel's view of the machine: QEMU-style user networking (the resolver is 10.0.2.3, see host.js wsNet).
echo "nameserver 10.0.2.3" >"$stage/etc/resolv.conf"
echo akuma >"$stage/etc/hostname"
cat >"$stage/etc/motd" <<'EOF'
Akuma is a bohemian operating system. Here it runs unmodified aarch64
Alpine userspace on kwemu, an AArch64 CPU emulator compiled to WebAssembly.

  dmesg             what the kernel has been saying
  uname -a          which kernel this is (not Linux)
  apk add <pkg>     install from Alpine (needs the network)
EOF
[ -x "$stage/usr/bin/tcc" ] && cat >>"$stage/etc/motd" <<'EOF'
  tcc hello.c && ./a.out
                    compile and run C with TinyCC (~/hello.c)
EOF
cat >>"$stage/etc/motd" <<'EOF'

This experiment was inspired by unkernel.dev by Pooya Parsa.
Read more about Akuma here: https://akuma.sh

EOF
mkdir -p "$stage/root" "$stage/tmp" "$stage/var/tmp" "$stage/etc/profile.d"
printf 'cat /etc/motd\ncd "$HOME"\n' >"$stage/etc/profile.d/live.sh"
chmod 1777 "$stage/tmp" "$stage/var/tmp"
rm -rf "$stage/var/cache/apk"/* "$stage/lib/apk/db/lock" 2>/dev/null || true

# Name, version, license, source package and aports commit of everything installed (for NOTICES).
awk -F: '/^P:/{p=$2} /^V:/{v=$2} /^L:/{l=$2} /^o:/{o=$2} /^c:/{c=$2}
	/^$/{ if (p != "") print p "\t" v "\t" l "\t" o "\t" c; p=v=l=o=c="" }
	END{ if (p != "") print p "\t" v "\t" l "\t" o "\t" c }' "$stage/lib/apk/db/installed" | sort >"${out%.tar}.packages"

cp "$stage/bin/busybox.static" "$(dirname "$out")/busybox.elf"
tar --format=ustar --owner=0 --group=0 --numeric-owner --sort=name -cf "$out" -C "$stage" .
echo "$out: $(du -h "$out" | cut -f1), $(wc -l <"${out%.tar}.packages") packages"
