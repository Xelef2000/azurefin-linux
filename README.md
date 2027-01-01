# Azurefin Linux 7.4 for Ubuntu 26.04 ARM64

[Signed APT testing channel](https://xelef2000.github.io/azurefin-linux/) ·
[Installation and recovery](ubuntu/README.md) ·
[Archive maintenance](ubuntu/apt/README.md)

For Surface Laptop 7 (13.8-inch, Romulus13). The EFI image is unsigned.
The Ubuntu build has passed virtual machine tests. Physical validation is pending.

## Shared Fedora baseline


This directory contains a local Fedora 44 ARM64 kernel candidate, release
7.4.0-azurefin.2.0.16.fc44. It is for bootc image assembly. Installing the RPM
alone does not generate the initramfs or update the boot entry.

The source package retains the active patches and configuration from the
v43 2.0.15 SRPM (COPR build 11558611). v42 was the last hardware-tested
baseline in the RTC investigation. v43 adds read-only firmware timer and
policy diagnostics. The experimental legacy alarm mode remains opt-in.
The Linux 7.4 archive hash comes from kernel.org's v7.x/sha256sums.asc.

Omarchy sources at 633203d139c768dfc4ebe10621e7f0225c0c19f0:

- [2707, GLINK wake control](https://github.com/omacom/omarchy-pkgs/blob/633203d139c768dfc4ebe10621e7f0225c0c19f0/pkgbuilds/linux-omarchy-aarch64/2707-rpmsg-qcom_glink_smem-Let-an-edge-s-wakeup-be-switched-off.patch)
  is imported as 0045. It defaults to enabled wake.
- [0067, DMIC routing](https://github.com/omacom/omarchy-pkgs/blob/633203d139c768dfc4ebe10621e7f0225c0c19f0/pkgbuilds/linux-omarchy-dtbs/0067-arm64-dts-qcom-romulus13-power-the-DMICs-from-vdd-micb.patch)
  is adapted as 0046 for Azurefin's minimal Romulus13 DTS. The shared
  speaker, headphone and analog microphone routes are preserved.

The RPM also installs an Azurefin systemd sleep hook. For suspend on
USB power it temporarily disables wake on the Romulus13 ADSP GLINK edge.
It leaves existing disabled settings alone and skips a queued RTC wakealarm.
The check samples sysfs before sleep. Later alarms and timers outside the
Linux RTC queue cannot be detected this way. For isolated RTC testing use
a test image without the hook. Direct writes to /sys/power/state bypass
systemd sleep hooks.

## Build and check

Run from this directory with rootless Podman on Fedora 44. The container
installs build tools explicitly for an LLVM cross-build. The source package
can also be rebuilt natively on Fedora 44 aarch64.

    podman build -f Containerfile.build -t localhost/azurefin74-build:fc44 .
    bash build-local.sh
    python3 scripts/test-glink-wake.py
    python3 scripts/verify-candidate.py work/RPMS/aarch64/kernel-azurefin-7.4-2.0.16.fc44.aarch64.rpm

For the SRPM alone run bash scripts/make-srpm.sh. The hooks and patches are
included. Test on hardware with attended systemctl suspend on USB power and
on battery, verify lid and power-key resume, check wake restoration, charging,
USB-C data and display, then record both internal microphone channels before
and after sleep. Test timed wake separately. Previous RTC tests missed the
alarm deadline, so keep manual wake available.
