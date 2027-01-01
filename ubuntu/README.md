[APT testing channel](https://xelef2000.github.io/azurefin-linux/) · [Maintainer guide](apt/README.md)

# Ubuntu 26.04 ARM64 • Surface Laptop 7 (13.8-inch, Romulus13)

Experimental upstream Linux 7.4.0 with the Azurefin 2.0.16 patches. This build
uses AppArmor by default. It lacks Canonical's downstream kernel patches and
automatic Ubuntu security updates. Keep the supported Ubuntu kernel installed.

## Before installing

Use only on a test system with an existing working boot path and recovery media.
The EFI image is unsigned. A setup that requires a trusted Secure Boot signature
will need a separately signed image. The modules are signed by this build's
kernel key. This package contains no DKMS headers, device firmware, IPTSD,
audio profiles or bootloader installer. The GLINK suspend workaround is supplied
as an inactive example under /usr/share/doc/linux-image-*/azurefin-glink-wake.
Suspend, timed wake, encrypted root unlock and peripheral support need hardware
tests. Have a USB keyboard available.

This first build targets the dracut-based Ubuntu 26.04.1 ARM64 image.
If apt proposes replacing your initramfs generator or removing a working
kernel, cancel. Check available space in /boot and the EFI partition.
Verify the release signatures through a trusted channel before using published
files. From a directory containing both release archives and SHA256SUMS run

    sha256sum -c SHA256SUMS
    k=7.4.0-azurefin-2.0.16-ubuntu1
    sudo apt install "./linux-image-${k}_7.4.0-2.0.16ubuntu1_arm64.deb"
    ls -lh "/boot/vmlinuz-$k" "/boot/initrd.img-$k" "/boot/romulus13-$k.dtb"

The package invokes Ubuntu kernel hooks, which can change the default boot
selection. Before restarting, verify that the original entry remains selectable
and that the new entry loads the three matching files above. The stock
flash-kernel hook can also populate /boot/dtbs/$k/qcom. For a manually managed
EFI boot entry, follow the working entry's layout and root arguments, copying
all three files to the filesystem the loader reads. Keep the old files intact.
Select the new entry once, then check uname -r, aa-status, storage and input.

To roll back, boot the previous Ubuntu kernel first. If you installed the
tracking package, remove linux-azurefin-romulus13 first. Remove any manually
created entry and its copied files, then run

    sudo apt purge linux-image-7.4.0-azurefin-2.0.16-ubuntu1

## Rebuild

From the source archive root on Fedora 44 with rootless Podman, Bash, Git,
curl and coreutils, run

    podman build -f Containerfile.build -t localhost/azurefin74-build:fc44 .
    JOBS=14 bash ubuntu/build.sh

The two pinned upstream archives are checked before patching. In a source
checkout they are downloaded if absent. The spec's prep stage applies the
same patches as Fedora. The LLVM build produces a fresh module key. Rebuilds
therefore have different hashes. The final package is assembled using Ubuntu
26.04 dpkg-deb. Output is in work/ubuntu/dist. To repeat packaging after a
successful compile, run bash ubuntu/pack.sh. Never publish the build directory,
which contains the private module signing key.
