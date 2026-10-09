# Azurefin kernel

A custom Linux kernel RPM for **Fedora 44 aarch64 on the Surface Laptop 7
13-inch (Romulus13)**. It supplies the kernel used by
[Azurefin](https://github.com/Xelef2000/azurefin).

This branch prepares the rebase to **ELLX Linux 7.3.0-rc3**. See
[REBASE-7.3.0-rc3.md](REBASE-7.3.0-rc3.md) for patch decisions and validation.
It has not been boot-tested on a Surface.

## For users

Install the complete Azurefin system using its
[installation guide](https://github.com/Xelef2000/azurefin#installation).
This kernel RPM alone does not configure firmware, the device tree or the
initramfs needed to boot a Surface.

Packages are built in
[the azurefin-kernel COPR](https://copr.fedorainfracloud.org/coprs/xelef2000/azurefin-kernel/).

## Hardware support

The patch set adds Surface touch input and DMA/SPI fixes, Wi-Fi and USB
workarounds, power reporting and experimental OV02C10 camera support.
Encrypted internal-SSD boot and basic camera capture have been tested as part
of Azurefin. The 15-inch model and Secure Boot are not validated.

Camera colour/flicker tuning, suspend battery drain and intermittent device
initialization remain open issues. Speaker gain limits are retained; this is
not a complete thermal speaker-protection implementation.

## Build

On a host with Bash, curl and RPM build tools:

```sh
bash scripts/make-srpm.sh
```

The script downloads and verifies the pinned Linux source and writes a source
RPM under `work/SRPMS/`. To use an existing source archive, set
`KERNEL_SOURCE=/path/to/557ed1f34df3fe9abe544955d672da28898b1311.tar.gz`;
it is still checksum-verified.

Build the SRPM using Fedora 44 aarch64 in COPR or mock. Native ARM64 execution
is not needed merely to generate the source RPM. See
[RELEASING.md](RELEASING.md) for tagged-release automation.

The package does not run kernel-install or dracut scriptlets. The OS image
builder is responsible for firmware, initramfs generation and Romulus13 DTB
selection. No Microsoft-extracted firmware is bundled in the kernel.

## Code origins

- [Linux](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/)
  supplies the base kernel and existing Qualcomm/Surface platform support.
- [nix1e](https://github.com/orvitpng/nix1e) supplies the reference QSPI/GPI
  changes, SPI-HID integration and Wi-Fi workaround.
- The [SPI-HID v4 series](https://lore.kernel.org/all/20260609-send-upstream-v4-0-b843d5e6ced3@chromium.org/)
  is the original submitted driver series used by that integration.
- [ELLX-Kernel](https://github.com/ProgrammerIn-wonderland/ELLX-Kernel) supplies
  the pinned 7.3.0-rc3 base, including QSPI support and camera PHY/CAMSS
  backports. Azurefin retains its existing SPI-HID transport as a separate patch.
- [Bryce Hoehn's camera work](https://github.com/bryce-hoehn/linux-surface-laptop-7/blob/main/patches/outgoing/ov02c10/0004-OV02C10-camera-device-tree.patch)
  supplies the Romulus camera wiring.
- Battery reporting follows the
  [Qualcomm battery-manager series](https://lore.kernel.org/linux-pm/20260806-b4-battmgr-multiport-usb-v2-1-1a6dd1e06cc2@oss.qualcomm.com/).
- Azurefin's additional DMA completion/order, SPI resume, power-management and
  compatibility fixes are identified in the patch headers.

Patch files and license notices preserve the detailed attribution. The rebase
notes map the previous patches to their replacements or the ELLX base.
