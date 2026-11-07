# Fresh upstream 7.4-rc1 port from working 7.2

Branch: `testing/linux-7.4-rc1-from-7.2`.
Parent: `4115fee` (`testing/firewalld-inet-fib`), the Azurefin 7.2 RPM
with camera support and both firewall fixes. No commits or patches were taken
from the ELLX 7.3 rebase. The original branches remain intact.

Upstream source: https://git.kernel.org/torvalds/t/linux-7.4-rc1.tar.gz
Tag `v7.4-rc1` resolves to `6628e7d4c6b25c8d18f1345e3a20d21829aae7e4`.
SHA-512 (enforced by `scripts/make-srpm.sh`):

```
ba2c8788888a4f2e4b8895f377d924aff463954f636bb491fe4199d1f7c4a8c2dc746fdfe08c3314135afec8b283ab6b41542dcc571dc53c365c45f9842865a7
```

RPM version is `7.4~rc1`; source directory/version is `7.4-rc1`. Release starts
at 1. The checked-in configuration seed is unchanged from 7.2.

## Patch disposition

| 7.2 patches | 7.4-rc1 treatment |
| --- | --- |
| 0001, 0003–0017, 0019–0022, 0024, 0030–0032 | Retained from the working 7.2 stack. |
| 0002 | Adapt QSPI match data to upstream `geni_spi_desc` resource callbacks; return errors through the scoped runtime-PM guard. Preserve QSPI protocol, DMA and startup behavior. |
| 0018 | Omitted: upstream X1E80100 battery properties already include capacity. |
| 0023 | Preserve QSPI event-state tracking; invalidate after successful resource power-on in the upstream resume callback. |
| 0025 | Omitted: camera clock-controller additions are upstream. |
| 0026–0029, 0033 | Omitted: upstream has its own MIPI CSI2 PHY and graph-based CAMSS integration. Legacy PHY detection is now dynamic; the old resource flags and conversion cleanups no longer apply. |
| New 0034 | Adapt the retained camera DTS to upstream: independent PHY nodes on the SoC bus, sensor → PHY → CAMSS graph, 1-based data lanes, upstream clock and supply names. Preserve board regulators, GPIOs, sensor clock and link frequency. |

Omitted patch files remain in SOURCES as historical references; the RPM spec
is the authoritative applied series. Existing context tolerance of two lines
is retained for the imported patches; no failed hunks are skipped.

## Local validation (2026-11-02)

- Source archive checksum, SRPM generation and RPM `%prep` pass.
- AArch64 compilation passes for GPI, GENI SPI, SPI-HID, ath12k, PS883x,
  Qualcomm PCIe, battery manager, CAMSS, Qualcomm PHY drivers, OV02C10,
  inet FIB and NetBIOS conntrack objects.
- Both Romulus13 and Romulus15 DTBs compile.
- The seed config is byte-identical to the 7.2 parent. Local resolved config
  retains SPI-HID, camera PHY, OV02C10 and both firewall modules.
- X1E80100 capacity and the four existing speaker gain caps remain present.
- Source-directory and upstream archive release-content audits pass.
- Shell syntax and non-patch whitespace checks pass. Unified-diff context
  in patch files contains intentional leading spaces before tabs.

Compilation used `/usr/bin/clang` 22.1.8, `/usr/bin/gcc` for host tools and
LLD 19.1.6. The local toolchain lacks the required Rust setup, so local
`olddefconfig` disables Rust. The seed still enables it and the RPM retains
its Rust build requirements. These checks do not validate Rust, full kernel
linking, RPM installation, DT schemas, or hardware behavior.

Logs and artifacts are under this worktree's ignored `work/` directory:
`srpm.log`, `prep.log`, `compile-all-final.log`, `archive-audit.log`, and
`SRPMS/kernel-azurefin-7.4~rc1-1.fc44.src.rpm`.

## Initial validation plan (historical)

Build the SRPM in Fedora 44 aarch64 with the declared build dependencies,
then test boot, touchpad/touchscreen, camera capture, Wi-Fi, audio and
suspend/resume with the known-working 7.2 boot entry available.
At that point no binary kernel or OS image had been published by this port.

## Continuation after Bluetooth rollout (2026-11-03)

Added the identical opt-in read-only SCM storage patch and source invariant
checker from the hardware-tested Linux 7.2 Bluetooth baseline. The module
remains disabled until explicitly requested on Romulus13; no write/erase
operations are included. The dual-MSI audit policy is retained as metadata.
None of the separate 7.2 keyboard-wake diagnostic or PM-reporting patches are
imported. Upstream 7.4 interrupt-controller behavior still needs hardware tests.

Candidate RPM release: `7.4~rc1-1.0.1.fc44`, isolated from the normal channel.
Complete source preparation and read-only source invariants pass with patch
0035. This does not establish hardware compatibility on 7.4. The normal 7.2
release and currently running Surface remain unchanged. Full Fedora ARM64
build and signed candidate boot testing are the next gates.

Full isolated COPR build submitted from commit 429c605:
https://copr.fedorainfracloud.org/coprs/build/11251520

The subsequent baseline reconciliation also imports five packaging safety
assertions for the SCM module from the released branch. Kernel source patches,
configuration and compiler commands remain unchanged; the submitted SRPM does
not yet contain those extra `%check` assertions. Confirm their results against
the build output before reusing the binary; do not claim identical spec files.
Both SCM-related ARM64 objects compiled locally before submission. The kernel
had not yet been installed on the Surface or promoted to the update channel.

To regenerate the source RPM:

```sh
bash scripts/make-srpm.sh
```

## Speaker resume candidate (2026-11-04)

COPR 11251520 succeeded; its RPM was reused in signed v0.0.28-alpha.
Boot, input, networking, battery reporting, camera and initial speaker playback
passed. Deep sleep resumed through the power button, but speakers stayed silent.
Restarting PipeWire/WirePlumber did not recover them. Both WSA884x devices
reported UNATTACHED, whereas the WCD9380 devices remained Attached. The WSA
controller was runtime-active; a read-only debugfs snapshot showed slave-status
register 0x1090 = 0x01, with no assigned slave slots marked attached.

Patch 0036 imports Ajay Kumar Nandam's standalone WSA patch 4/5:
https://lkml.rescloud.iu.edu/2609.3/08864.html
Message-ID: 20260928-xo-sd-runtimepm-v1-final-v1-4-e3ebade3aeb7@oss.qualcomm.com
The mailing-list HTML was decoded into the original diff (including tabs and
HTML entities); lore raw retrieval returned HTTP 403. Source attribution is
retained. No other patches from that series are included.

This replaces PM-clock handling with explicit balanced prepare/enable calls
and uses runtime callbacks for system sleep. It is a plausible targeted test
of the changed WSA power path, not proof of the root cause. It does not modify
gain limits, mixer defaults, SoundWire enumeration or Bluetooth behavior.
The patch applies with zero fuzz (line offsets only), and the modified driver
compiles for ARM64. Candidate RPM release is 7.4~rc1-2.0.1.fc44.

Keep the working 7.2 deployment pinned. Before promotion, repeat speaker playback
before and after multiple deep-sleep cycles, confirm both WSA devices reattach,
and recheck input, Wi-Fi, camera and power reporting. No automatic volume raises,
amplifier resets or permanent userspace restart workarounds are introduced.

## Hardware validation and integration (2026-11-07)

The speaker-resume RPM from COPR build 11259874 was reused, not rebuilt:
`kernel-azurefin-7.4~rc1-2.0.1.fc44.aarch64`, kernel release
`7.4.0-rc1-azurefin.2.0.1.fc44`. The user subsequently confirmed working speaker
playback after reboot and after another sleep/resume test. This supersedes the
initial speaker blocker above, but does not establish the cause of every
earlier audio failure or constitute long-duration reliability testing.

The same RPM was retained for the signed v0.0.29-alpha, v0.0.30-alpha and
v0.0.31-alpha images. Reboots, Nix installation and an OS update passed on the
Surface; Wi-Fi and touch were user-confirmed. Earlier camera and power-button
resume tests also passed. A read-only check on November 7 confirmed the exact
installed RPM and all four SoundWire devices reporting `Attached`; no volume,
amplifier or suspend settings were changed during that check.

Azurefin v0.0.31-alpha now uses this exact signed image on the testing channel.
Do not submit another COPR build merely to merge this branch: the image pins
the existing RPM from `xelef2000/azurefin-kernel:custom:linux74-rc1`. Publishing
a new kernel GitHub release would trigger a differently numbered rebuild and
would require separate validation.

Deferred: clock drift/UEFI RTC writeback (`testing/linux74-rtc-clock`), reliable
keyboard wake, suspend power optimization, camera tuning and wider hardware
coverage. No experimental clock or keyboard-wake branch is merged here.
The opt-in SCM module remains read-only; its automatic address-discovery
behavior was validated on 7.2, not re-established by these 7.4 tests.
