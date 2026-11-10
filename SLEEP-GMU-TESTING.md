# GMU synchronization experiment

Kernel 7.4-rc1 release 2.0.4 builds on the QCE-only 2.0.3 candidate.
On the Surface Laptop 7 Romulus13, QCE binding synchronized all 19
interconnect providers and restored DDR sleep (~94% of suspend time).
The long trial measured 2.442 Wh over 2h23m40s suspended, about 1.02 W,
with no AOSD or CXSD residency. GCC and GPUCC remain unsynchronized,
with boot logs naming the unbound GMU as their pending consumer.

## Changes and provenance

Patches 0039–0046 preserve the eight patches from Akhil P Oommen's
October 30, 2026 v2 GMU component-driver series, including original authors:
https://lore.kernel.org/r/20261030-gmu-sync-state-fix-v2-0-89d3082d97af@oss.qualcomm.com

Patch 0047 is a **downstream experimental follow-up**, not an accepted
upstream fix. It addresses findings in the series discussion: unavailable
GMU nodes, the MX power-domain link, preemption allocations during deferred
binding, teardown ordering and devfreq QoS notifier removal. It also moves
mutex initialization to the shared bind path. Preemption cleanup releases
all three buffer types, tolerates partial/repeated cleanup, and shuts down
an initialized timer before freeing the buffers.

The full series is applied as a unit; intermediate patches are not bootable
candidates. The source configuration is unchanged. QCE algorithms remain
disabled by default. No firmware, ignore-unused flags, PCIe policy or wake
sources are changed for this experiment.

## Validation and deployment gates

- [x] All eight upstream patches apply to the QCE source with zero fuzz/offsets.
- [x] Full RPM preparation and arm64 olddefconfig complete successfully.
- [x] Prepared MSM source matches the independently audited source tree.
- [x] Local follow-up passes checkpatch (no errors/warnings; no signoff check).
- [x] Source release-content audit passes.
- [ ] Full aarch64 COPR compilation, RPM checks and signature verification.
- [ ] Signed image derived from immutable v37; only the kernel package changes.
- [ ] Preserve/pin v37 and the earlier v34 rollback before staging.
- [ ] Coordinate reboot with the user for encrypted-root unlock.
- [ ] Verify GMU binding, GCC/GPUCC sync, QCE behavior and graphics acceleration.
- [ ] Smoke-test display, input, networking, camera and speakers.
- [ ] Short unplugged suspend: successful resume, sleep counters and errors.
- [ ] Longer unplugged suspend: energy delta and actual suspend duration.
- [ ] Repeat before any promotion or claim of resolved sleep drain.

Compilation does not validate deferred-probe failure paths or suspend behavior.
No live GPU unbind is planned on the user's running graphical session. If the
new kernel fails graphics or resume, return to the pinned QCE-only image.
The normal testing channel is not promoted by this experiment.
