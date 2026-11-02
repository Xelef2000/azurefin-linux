# Linux 7.2 GPIO wake-routing experiment

Goal: wake Romulus13 from deep sleep using the built-in keyboard, while keeping
the tested pre-ELLX graphics and SPI-HID baseline and read-only SCM storage module.

## Evidence

The SAM keyboard controller exposes a wake interrupt on TLMM GPIO 91. Its
power/wakeup defaults to disabled. Enabling it alone did not wake the device
on Space; a power-button press resumed it. SAM's IRQ counter remained zero.
Linux 7.2 supplies GPIO 91 -> PDC 157 in its map, but sets nwakeirq_map to zero,
bypassing PDC routing. This is a concrete blocker, not proof that routing is
the only missing part of keyboard wake or the cause of the long power press.

## Upstream provenance

Unmodified patches from torvalds/linux, in order:

- 83e089ef0d4e045efa743dcbc8de5ea0a9e4195d: restructure PDC versions.
- 60caa95aa14aed8d05abc03b70e2ff14e5ab6820: descriptor refactor.
- 45af2d61edf62938b021b86439a1dd797fd74a91: distinguish GPIO and direct SPI.
- ad01c2b2f29163ca0bbe1fd4f9343fbc5119c239: pass-through/secondary-mode support.
- d307a7e7d9395875022ef89e6179118afb66eca8: fix kernel-doc name.
- 77fbc756d9cbe53a9496cb2c53ae209d37d5af2d: restore X1E PDC wake mapping.

The mode change uses the existing SCM I/O interface to configure a volatile
interrupt-controller register. It does not add storage write/erase commands;
the separate Bluetooth provisioning reader remains read-only.

Do not cherry-pick just the map enable: earlier PDC support did not handle
firmware-configured secondary mode and could break GPIO interrupts.
No deeper CPU idle states, device-tree changes, graphics changes, or automatic
SAM wake enablement are included. SAM wake is enabled temporarily for testing.

## Validation

- [x] RPM source preparation applies the complete patch series.
- [ ] Full isolated COPR build and RPM checks.
- [ ] Signed candidate image with the exact successful RPM.
- [ ] Boot with working keyboard, touchpad, display and firmware store.
- [ ] Confirm SAM GPIO IRQ routes through the wake-controller hierarchy.
- [ ] Enable SAM wake and test ordinary keys from deep sleep, user present.
- [ ] Test short power-button press and lid-open separately.
- [ ] Check spontaneous wakes and sleep power consumption before persisting.

Keep the known-working Linux 7.2 deployment pinned. Request user readiness
before reboot or suspend; never use forced power-off as a routine test.
