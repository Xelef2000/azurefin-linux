# Azurefin kernel

A custom Linux kernel RPM for **Fedora 44 aarch64 on the Surface Laptop 7
13-inch (Romulus13)**. It supplies the kernel used by
[Azurefin](https://github.com/Xelef2000/azurefin).

This branch ports the working Linux 7.2 kernel onto upstream **7.4-rc1**.
See [rebase notes](REBASE-7.4-rc1.md) for provenance and validation status.
Release 2.0.2 adds upstream v4l2loopback 0.15.3, built against this kernel
and signed using its trusted build key. Integrity lockdown remains enabled.
Build: https://copr.fedorainfracloud.org/coprs/build/11284730 .
The signed Azurefin v0.0.34-alpha image passed camera preview, input-only pause
recovery, and idle hardware-release tests on Romulus13. Camera integration is
provided by separate Azurefin camera packages; the kernel alone does not load
the loopback module automatically.
Boot, input, networking, camera and speaker playback have been tested on
Romulus13. RPM release 2.0.1 includes an upstream WSA clock-management patch;
the user confirmed speaker playback after subsequent suspend/resume tests.
It also retains the opt-in, read-only SCM storage module for factory Bluetooth
address detection. That module was hardware-tested on 7.2, not yet on 7.4.
No write/erase capability or automatic boot-time storage probe is included.
Manual Bluetooth address entry remains supported. See
[validation and safety notes](SCM-STORAGE-EXPERIMENT.md).

## For users

Install the complete Azurefin system using its
[installation guide](https://github.com/Xelef2000/azurefin#installation).
This kernel RPM alone does not configure firmware, the device tree or the
initramfs needed to boot a Surface.

Packages are built in
[the azurefin-kernel COPR](https://copr.fedorainfracloud.org/coprs/xelef2000/azurefin-kernel/).
The tested 7.4-rc1 RPM is currently in its `custom:linux74-rc1` build source;
Azurefin pins that exact package rather than rebuilding it for promotion.

## Hardware support

The patch set adds Surface touch input and DMA/SPI fixes, Wi-Fi and USB
workarounds, power reporting and experimental OV02C10 camera support.
Encrypted internal-SSD boot and basic camera capture have been tested as part
of Azurefin. The 15-inch model and Secure Boot are not validated.

Camera colour/flicker tuning, suspend battery drain and intermittent device
initialization remain open issues. Speaker gain limits are retained; this is
not a complete thermal speaker-protection implementation.
Use the power button to wake from deep sleep. Reliable wake from every keyboard
key and clock/UEFI RTC persistence remain deferred work, not fixes in this release.

## Build

On a host with Bash, curl and RPM build tools:

```sh
bash scripts/make-srpm.sh
```

The script downloads and verifies the pinned Linux source and writes a source
RPM under `work/SRPMS/`. To use an existing source archive, set
`KERNEL_SOURCE=/path/to/linux-7.4-rc1.tar.gz`; it is still checksum-verified.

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
  the camera PHY/CAMSS backports; patches 25–31 retain commit IDs and authorship.
- [Bryce Hoehn's camera work](https://github.com/bryce-hoehn/linux-surface-laptop-7/blob/main/patches/outgoing/ov02c10/0004-OV02C10-camera-device-tree.patch)
  supplies the Romulus camera wiring.
- Battery reporting follows the
  [Qualcomm battery-manager series](https://lore.kernel.org/linux-pm/20260806-b4-battmgr-multiport-usb-v2-1-1a6dd1e06cc2@oss.qualcomm.com/).
- Azurefin's additional DMA completion/order, SPI resume, power-management and
  compatibility fixes are identified in the patch headers.

Patch files and license notices preserve the detailed attribution.

The read-only SCM interface and storage driver are adapted from Junhao Xie's
[linux-radxa-qcom work](https://github.com/strongtz/linux-radxa-qcom); original
commit IDs and the safety restrictions are recorded in the validation notes.
