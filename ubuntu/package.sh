#!/bin/bash
set -euo pipefail
cd /src/work/ubuntu
k=$(cat BUILD/kernel-azurefin-7.4-build/linux-7.4/include/config/kernel.release)
pkg=linux-image-$k
version=7.4.0-2.0.16ubuntu1
mkdir -p pkg/DEBIAN dist
cat > pkg/DEBIAN/control <<END
Package: $pkg
Version: $version
Architecture: arm64
Maintainer: Azurefin contributors <felix@niederer.dev>
Section: kernel
Priority: optional
Depends: linux-base (>= 4.15), kmod, dracut
Installed-Size: $(du -sk pkg/boot pkg/usr | awk '{s+=$1} END {print s}')
Description: Experimental Azurefin kernel for Surface Laptop 7 (Romulus13)
 Includes matching modules and device tree for Ubuntu 26.04 ARM64.
 Unsigned EFI image. Device firmware and userspace services are separate.
END
for phase in preinst postinst prerm postrm; do
    sed -e "s/@VERSION@/$k/g" -e "s/@PHASE@/$phase/g" /src/ubuntu/maintainer.sh > "pkg/DEBIAN/$phase"
    chmod 755 "pkg/DEBIAN/$phase"
    dash -n "pkg/DEBIAN/$phase"
done
(cd pkg && find boot usr -type f -print0 | LC_ALL=C sort -z | xargs -0 md5sum > DEBIAN/md5sums)
deb="${pkg}_${version}_arm64.deb"
dpkg-deb --root-owner-group -Zzstd -z6 --build pkg "dist/$deb"
cd dist
dpkg-deb --info "$deb"
sha256sum "$deb" > SHA256SUMS
