# QCE interconnect synchronization candidate

## Trigger and hardware evidence (November 10, 2026)

User reported 92% -> 55% overnight. Surface Laptop 7 Romulus13 is booted into
signed Azurefin v0.0.34-alpha, kernel 7.4.0-rc1-azurefin.2.0.2.fc44;
v35 is staged, with the same kernel and package inventory.

Journal records deep suspend from 00:00:15 to 09:16:08 CET without intermediate
full resumes. At reported full capacity 48.84 Wh, the percentage loss implies
about 18.1 Wh / 9.26 h = 1.95 W. This is an estimate, not a bracketed energy
measurement; the device was already charging when inspected.

AOSD, CXSD and DDR sleep counts/durations remain zero. QCE (1dfa000.crypto)
is enabled in DT but unbound, and the running kernel contains no qcrypto module.
Both 1700000.interconnect (aggre2_noc) and interconnect-1 (mc_virt) report
state_synced=0. Logs explicitly name QCE as the pending consumer. Interconnect
summary retains INT_MAX initial requests across multiple fabrics.

Exact 7.4-rc1 drivers/interconnect/core.c waits for all providers before dropping
initial votes. The input configuration requests QCE=m, but olddefconfig removes
it because the upstream Kconfig requires BROKEN. Simply forcing the original
crypto implementation back on is inappropriate: it can race secure firmware.

## Candidate

Kernel release 2.0.3 backports Bartosz Golaszewski's two reviewed v11 patches:

- https://lore.kernel.org/all/20261022-qce-fixes-broken-label-v11-1-0d33c34fd0c3@oss.qualcomm.com/
- https://lore.kernel.org/all/20261022-qce-fixes-broken-label-v11-2-0d33c34fd0c3@oss.qualcomm.com/

They retain the driver's runtime power management while leaving algorithm
registration disabled by default (`do_register_algos=false`). No modprobe or
cmdline setting enables crypto offload. The test is for power management only;
opt-in crypto offload is not part of this validation. The existing kernel
already has the runtime-PM implementation; both patches apply with zero fuzz.
The source series lists crypto self-test prerequisites; this candidate does not
claim validation of those algorithms or enable their registration.

The exact matching failure and successful deep-sleep test on another X1E80100
machine are recorded here (supporting evidence, not a Surface result):
https://lists.openwall.net/linux-kernel/2026/10/22/573

Keep the tested camera, audio, input and firmware changes; do not alter sleep
mode, ignore-unused flags, PCIe policy, wake sources or firmware in this trial.
The Wi-Fi PCIe L2 timeout remains another lead if platform collapse is still
blocked after synchronization is corrected.

## Validation checklist

- [x] Capture baseline running kernel, logs, sleep statistics and sync state.
- [x] Apply both patches to exact 7.4-rc1 sources with zero fuzz.
- [x] Run full RPM preparation and olddefconfig; QCE=m now survives.
- [x] Audit staged source contents.
- [x] Complete isolated COPR build and RPM signature/module checks.
- [ ] Prepare test deployment preserving a known-working rollback.
- [ ] Boot with user ready for encrypted-root unlock.
- [ ] Confirm QCE binds, algorithms remain disabled, device runtime-suspends,
      all interconnect providers sync, and initial INT_MAX votes disappear.
- [ ] Short suspend: measure AOSD/CXSD/DDR deltas and check resume, storage,
      networking, keyboard/touchpad, camera and speaker behavior.
- [ ] Longer unplugged test: measure before/post/settled energy and elapsed
      CLOCK_BOOTTIME, accounting for battery quantization and RTC clock jumps.
- [ ] Repeat successful long test before claiming a sleep-drain fix or promotion.

Read-only local sleep instrumentation records pre/post/20-second-settled JSON
under /var/log/azurefin-sleep, including CLOCK_BOOTTIME and CLOCK_MONOTONIC.
It is not a periodic sampler, does not trigger sleep/wake, and changes no power
policy. It is currently device-local, not part of the distro release.

## Candidate build results

COPR build [11296288](https://copr.fedorainfracloud.org/coprs/build/11296288)
succeeded. The downloaded aarch64 RPM passed digest/signature verification
against the previously used azurefin-kernel COPR key in an isolated RPM database.
Both qcrypto and v4l2loopback have the expected 2.0.3 vermagic and kernel-generated
signer. The RPM checks confirm QCE=m and default-disabled algorithm registration.

Image draft: https://github.com/Xelef2000/azurefin/pull/40
Tag-only signed candidate: v0.0.36-alpha, source 0e2d800.
Build: https://github.com/Xelef2000/azurefin/actions/runs/42790929556
No release-channel promotion or hardware boot yet.
