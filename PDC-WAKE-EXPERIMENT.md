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
- f790ea0b699d95d18572979b1bc1673d8f31eb3c: forward edge interrupt
  acknowledgement from pinctrl to PDC (required companion patch).

The mode change uses the existing SCM I/O interface to configure a volatile
interrupt-controller register. It does not add storage write/erase commands;
the separate Bluetooth provisioning reader remains read-only.

Do not cherry-pick just the map enable: earlier PDC support did not handle
firmware-configured secondary mode and could break GPIO interrupts.
No deeper CPU idle states, device-tree changes, graphics changes, or automatic
SAM wake enablement are included. SAM wake is enabled temporarily for testing.

## Validation

- [x] RPM source preparation applies the complete patch series.
- [x] Initial 3.0.2 isolated COPR build and RPM checks.
- [x] Signed v22 candidate image with the exact successful RPM.
- [x] Boot with working keyboard, touchpad, display and firmware store.
- [ ] Confirm SAM GPIO IRQ routes through the wake-controller hierarchy.
- [ ] Enable SAM wake and test ordinary keys from deep sleep, user present.
- [ ] Test short power-button press and lid-open separately.
- [ ] Check spontaneous wakes and sleep power consumption before persisting.

Keep the known-working Linux 7.2 deployment pinned. Request user readiness
before reboot or suspend; never use forced power-off as a routine test.

## Repeated-wake failure and corrected candidate

The initial six-patch backport omitted the pinctrl acknowledgement companion
from the same upstream series. GPIO edge interrupts routed through PDC used
handle_fasteoi_irq, without invoking the parent's irq_ack callback. Secondary
PDC mode requires that callback to clear its edge latch. Patch 0042 imports
the upstream fix unchanged; build 3.0.3 adds it to the 3.0.2 baseline.

Hardware testing of 3.0.2 showed one successful Space wake followed by failures
where lid wake still worked. SAM wake stayed enabled and its IRQ count did not
increase on failed attempts. A traced failing cycle had successful SAM/UART PM
callbacks in the expected order, without the intermittent UART drain warning.
This is consistent with a routing/re-arming problem, but does not establish
PDC secondary mode or prove patch 0042 fixes this particular device.

- [x] Corrected 3.0.3 source preparation and safety checks.
- [ ] Corrected 3.0.3 full COPR build.
- [ ] Signed candidate and user-approved reboot.
- [ ] Repeated short and long deep-sleep keyboard-wake tests.

No custom diagnostic instrumentation, persistent wake enablement, automatic
reboot, or normal update-channel promotion is included in this correction.
