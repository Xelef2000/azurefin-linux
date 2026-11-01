# ELLX 7.3.0-rc3 rebase preparation

Prepared on `testing/ellx-7.3.0-rc3` from Azurefin commit
`666b230` (the current 7.2 kernel RPM plus camera support).

The source is [ELLX-Kernel branch 7.3.0-rc3](https://github.com/ProgrammerIn-wonderland/ELLX-Kernel/tree/7.3.0-rc3),
pinned to [`557ed1f34df3fe9abe544955d672da28898b1311`](https://github.com/ProgrammerIn-wonderland/ELLX-Kernel/commit/557ed1f34df3fe9abe544955d672da28898b1311).
Both the spec and SRPM builder use the immutable commit archive, whose SHA-512 is:

```text
9f1bfabb1dd9a9d248b1019f8675c4331e16ef9b4cb209e2f512e15f192bf0d2c521c7c298fbfaa2830a1a63db3f9696db61442b29f2f4b31b13730d0cf9836d
```

RPM Version is `7.3.0~rc3`, sorting after 7.2 and before 7.3.0. The kernel's
own version remains `7.3.0-rc3`, with the existing Azurefin release suffix.
No release was published, COPR build submitted, image pin changed or device
updated as part of this preparation.

## Patch decisions

Numbers below refer to the old Azurefin series. Retained numbers stay stable
so the previous history remains easy to find.

| Old patches | Decision |
| --- | --- |
| 0001–0002, QSPI GPI/SPI support | Use ELLX's implementations. GPI contains the original changes; SPI also includes newer resource callbacks and tracing. |
| 0003–0004, HID documentation and SPI bus | Already present in ELLX. |
| 0005–0014, SPI-HID v4 and full-duplex support | Consolidated into 0005 against ELLX's different SPI-HID implementation. Retains the existing Azurefin OF/ACPI frontends, panel follower, tracing and full-duplex handling. Original in-file authorship/licenses retained. |
| 0015, Romulus touch wiring | Rebased to replace ELLX's touchpad-only node, reset pin states and GPIO65 regulator with Azurefin's current touchscreen and touchpad include. This avoids competing GPIO ownership and preserves the SPI-HID v4 properties. ELLX's camera wiring remains intact. |
| 0016, ath12k rfkill | Retained. |
| 0017, PS883x power workaround | Rebased against ELLX's probe path; still suppresses SAFE/USB2 resets and the initial probe reset. Remains an experimental workaround with the original scope. |
| 0018, battery capacity | Retained for the X1E80100 property list. |
| 0019, ath12k station power save | Retained. |
| 0020, RPMh stats QMP | Retained. |
| 0021, PCIe link-down OPP | Retained. |
| 0022, GPI completion matching | Retained. |
| 0023, QSPI event state | Rebased onto ELLX's resource callbacks. Invalidates the state after successful power-on and on GPI errors, and restores event setup only when needed. |
| 0024, DMA ring ordering | Retained. |
| 0025–0031, camera SoC/PHY/CAMSS support | Supplied by ELLX; remove the duplicate backports. |
| 0032, Romulus camera wiring | Already present in ELLX. |
| 0033, camera backport cleanups | Retained: SM6350 legacy-PHY flag and unused iterator removal. |

The consolidated SPI-HID patch was constructed from the original checksum-pinned
Linux 7.2 archive after replaying the old Azurefin series, rather than importing
untracked build-directory edits. Its source provenance is the SPI-HID v4 series
and nix1e integration recorded in README.md and the previous patch history.

The checked-in configuration remains the Azurefin seed. `%prep` runs
`olddefconfig` and explicitly enables `SPI_HID`, `SPI_HID_CORE`, `SPI_HID_OF`,
`VIDEO_OV02C10`, `PHY_QCOM_MIPI_CSI2` and `FS_VERITY`. The RPM checks still enforce
empty embedded firmware, SELinux, EFI stub, PCIe hotplug and speaker gain caps.

## Validation

Local checks on 2026-10-09:

- All twelve patches apply with `--fuzz=0`; RPM `%prep` also passes.
- `make-srpm.sh` verifies the archive and creates
  `work/SRPMS/kernel-azurefin-7.3.0~rc3-1.fc44.src.rpm`.
- RPM version comparisons confirm 7.2 < 7.3.0~rc3 < 7.3.0.
- AArch64 compilation passes for GPI, GENI SPI, SPI-HID core/OF, PS883x,
  battery manager, ath12k core/MAC, Qualcomm PCIe, CAMSS, MIPI CSI2 PHY and
  OV02C10. Both Romulus13 and Romulus15 DTBs compile. Decompiling Romulus13
  confirms both HID-over-SPI nodes, their regulators and the OV02C10 camera.
- The input driver files, binding and touch include match the reconstructed
  7.2 Azurefin versions byte-for-byte. Required configuration, the X1E80100
  capacity property and all four existing speaker gain caps were checked.
- Both source staging (`audit-release.py tree`) and the unpacked archive
  contents (`audit-release.py tar`) pass the release-content audit.
- Shell syntax and non-patch whitespace checks pass. Unified-diff context
  inside patch files legitimately contains leading spaces before tabs.

These are focused compilation checks, not a complete kernel/RPM build or a
hardware test. They used host Clang 22.1.8 and LLD 19.1.6. Host Rust sources and
bindgen are absent, so local `olddefconfig` disables Rust; the checked-in seed
still requests Rust and the RPM still requires the full Fedora build toolchain.
No conclusion about Rust compilation or final module linking follows from these
checks. The resulting kernel release is `7.3.0-rc3-azurefin.1.fc44`.

Local logs are in this worktree's `work/prep.log` and `work/source-audit.log`,
with focused compilation logs under the original checkout's
`work/ellx-rebase/compile*.log`.

## Reproduce and finish validation

### Hardware candidate result (2026-11-01)

COPR retry [11240203](https://copr.fedorainfracloud.org/coprs/build/11240203)
completed successfully, including RPM checks. The signed v0.0.17-alpha base
booted on the 13-inch device with full-disk encryption and the persistent
firmware store intact. Wi-Fi and USB Ethernet connected, no systemd units
failed, and battery reporting, camera enumeration and both iptsd instances
were present. The user confirmed multitouch after another fresh boot.

An earlier transient loss of multitouch gestures recovered without intervention.
This is unresolved, not a confirmed fix. Suspend/resume, camera capture and
speaker playback have not been revalidated on this kernel. Boot logs also
contain SPI-HID readiness, panel and trace-event warnings requiring follow-up.
The user approved promoting this kernel with these limitations recorded.

### Full-build failure and retry

COPR build 11240039 failed compiling `ubuntu/igh-ecat/master/eoe_request.o`:
the inherited EtherCAT Makefile unconditionally passed the GCC-only warning
`-Wmaybe-uninitialized` to Clang with WERROR enabled. Patch 0034 uses
`cc-option` to retain the warning only on supporting compilers. No drivers or
global warning checks were disabled. The previously failing AArch64 object
now compiles locally with `/usr/bin/clang` and `/usr/bin/gcc` as HOSTCC (the
Nix-wrapped host compiler cannot be used for this cross-build).

The retry uses RPM release 2; its source checksum and content audit pass.
Full RPM compilation, packaging checks, and hardware testing remain required.

### Resumed validation (2026-11-01)

- Rechecked ELLX's `7.3.0-rc3` branch: its tip remains the pinned
  `557ed1f34df3fe9abe544955d672da28898b1311` commit.
- Merged the current Azurefin primary branch (`2ffb1ef`), retaining the
  `NFT_FIB_INET` and `NF_CONNTRACK_NETBIOS_NS` firewall modules and RPM checks.
- Rebuilt the checksum-verified SRPM and passed the source-content audit.
- Repeated RPM preparation with zero patch fuzz. Local preparation used
  `--nodeps` because the host lacks parts of the Fedora Rust/build toolchain;
  this is not a substitute for the full RPM build.
- Verified the prepared config retains both firewall modules, SPI-HID core/OF,
  FS_VERITY and an empty EXTRA_FIRMWARE setting.
- Submitted the full Fedora 44 aarch64 build to the isolated COPR directory
  `xelef2000/azurefin-kernel:custom:ellx-73-rc3`:
  <https://copr.fedorainfracloud.org/coprs/build/11240039>.
  Build completion and hardware validation remain pending. This submission
  does not update the normal COPR repository or any OS image/device.

On a host with the spec's build dependencies installed:

```sh
bash scripts/make-srpm.sh
rpmbuild -bp --target aarch64 --define "_topdir $PWD/work" kernel-azurefin.spec
python3 scripts/audit-release.py tree work/SOURCES SOURCES/firmware-policy.json
```

A complete Fedora 44 aarch64 RPM build and hardware boot test are required before
promoting this branch into an OS image. Check input/iptsd startup, camera capture,
Wi-Fi/rfkill/power-save, battery reporting, USB-C charger/data handover and suspend
resume. Retain a bootable 7.2 rollback entry during hardware testing. In particular,
ELLX brings changes outside the twelve carried patches; applying and compiling
the patches does not establish equivalent hardware behaviour.
