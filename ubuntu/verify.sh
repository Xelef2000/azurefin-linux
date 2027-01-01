#!/bin/bash
# Inspect the packaged files without ever running the package's hooks on the host.
set -euo pipefail
cd "$(dirname "$0")/../work/ubuntu/dist"
sha256sum -c SHA256SUMS
k=7.4.0-azurefin-2.0.16-ubuntu1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
podman run --rm --network none -v "$PWD:/dist:ro,Z" -v "$tmp:/out:Z" \
    docker.io/library/ubuntu:26.04 bash -ec '
        set -- /dist/linux-image-*_arm64.deb
        test "$#" = 1
        test "$(dpkg-deb -f "$1" Architecture)" = arm64
        dpkg-deb -R "$1" /out
        cd /out
        md5sum --quiet -c DEBIAN/md5sums
    '
cd "$tmp"
grep -Fxq "Package: linux-image-$k" DEBIAN/control
grep -Fxq 'CONFIG_DEFAULT_SECURITY_APPARMOR=y' "boot/config-$k"
grep -Fxq 'CONFIG_EXTRA_FIRMWARE=""' "boot/config-$k"
test "$(od -An -tx1 -j56 -N4 "boot/vmlinuz-$k" | tr -d ' ')" = 41524d64
dtb="boot/romulus13-$k.dtb"
cmp "$dtb" "usr/lib/linux-image-$k/qcom/x1e80100-microsoft-romulus13.dtb"
[[ $(fdtget "$dtb" / compatible) == 'microsoft,romulus13 qcom,x1e80100' ]]
[[ $(fdtget -t s "$dtb" /sound audio-routing) == *'VA DMIC0 vdd-micb VA DMIC1 vdd-micb'* ]]
test ! -e usr/lib/firmware
test -z "$(find . \( -name '*.pem' -o -name '*.key' -o -type l \) -print -quit)"
mods="usr/lib/modules/$k"
count=$(find "$mods" -name '*.ko.zst' | wc -l)
test "$count" -eq "$((1 + $(wc -l < "$mods/modules.order")))"
echo "Verified ARM64 image, Romulus13 device tree and $count packaged modules."
