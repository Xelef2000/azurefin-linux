#!/bin/bash
# Run inside Ubuntu 26.04 with a read-only dist mount.
set -euo pipefail
cd /dist
sha256sum -c SHA256SUMS
set -- linux-image-*_arm64.deb
test "$#" = 1
deb=$1
grep -Fx "$(sha256sum "$deb")" SHA256SUMS
name=$(dpkg-deb -f "$deb" Package)
version=$(dpkg-deb -f "$deb" Version)
[[ $name == linux-image-*-azurefin-*-ubuntu* ]]
test "$(dpkg-deb -f "$deb" Architecture)" = arm64
meta=linux-azurefin-romulus13
mkdir -p /tmp/meta/DEBIAN
cat > /tmp/meta/DEBIAN/control <<END
Package: $meta
Version: $version
Architecture: arm64
Section: kernel
Priority: optional
Maintainer: Azurefin contributors <felix@niederer.dev>
Depends: $name (= $version)
Description: Azurefin testing kernels for Surface Laptop 7 Romulus13
 Tracks experimental Ubuntu 26.04 ARM64 kernels. Requires dracut.
 EFI images are unsigned. Keep a known-good Ubuntu kernel installed.
END
cd /site
pool=pool/main/a/azurefin
idx=dists/resolute-testing/main/binary-arm64
mkdir -p "$pool" "$idx"
cp "/dist/$deb" "$pool/"
dpkg-deb --root-owner-group -b /tmp/meta "$pool/${meta}_${version}_arm64.deb"
for file in "$pool"/*.deb; do
    dpkg-deb -f "$file"
    echo "Filename: $file"
    echo "Size: $(stat -c %s "$file")"
    echo "SHA256: $(sha256sum "$file" | cut -d' ' -f1)"
    echo
done > "$idx/Packages"
gzip -n -9c "$idx/Packages" > "$idx/Packages.gz"
cd dists/resolute-testing
{
    echo 'Origin: Azurefin'
    echo 'Label: Azurefin Romulus13 testing'
    echo 'Suite: resolute-testing'
    echo 'Codename: resolute-testing'
    echo 'Architectures: arm64'
    echo 'Components: main'
    echo "Date: $(LC_ALL=C date -Ru)"
    echo 'SHA256:'
    for file in main/binary-arm64/Packages{,.gz}; do
        printf ' %s %16d %s\n' "$(sha256sum "$file" | cut -d' ' -f1)" "$(stat -c %s "$file")" "$file"
    done
} > Release
