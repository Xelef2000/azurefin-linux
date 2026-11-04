# Romulus clock investigation, 2026-11-04

Branch `testing/linux74-rtc-clock` starts at `d62af8ecb6341705cecafad7c977b2704076ad02`
of `testing/linux-7.4-rc1-from-7.2`. The device runs
`7.4.0-rc1-azurefin.1.0.1.fc44`; the branch also contains the existing,
not-yet-deployed WSA sleep candidate.

## Findings

The currently demonstrated failure is unavailable network time. The local
`/etc/chrony.conf` replaced Fedora's public pool with `server pi.hole iburst`.
Both DHCP interfaces supply the same server, 192.168.1.3. Chrony had no usable
source in this boot: reachability 0, stratum 0, and `Not synchronised`.
The vendor `/usr/etc/chrony.conf` still has the normal Fedora public pool.

There is also evidence of a persistent RTC correction problem, but its cause
is not established. Logs from November 1–4 show successive boots needing
approximately 6,819–6,822 seconds of correction, including short reboots.
This is inconsistent with simply losing all elapsed time while powered off.

The PMK8550 RTC is present as `rtc0`, using `rtc-pm8xxx`, with `hctosys=1`.
The live device tree has `qcom,uefi-rtc-info` and `qcom,no-alarm` and does not
have `allow-set-time`. This matches upstream Hamoa configuration: time setting
changes the `RTCInfo` UEFI offset rather than the PMIC counter. HCTOSYS and
SYSTOHC are enabled and both select `rtc0`.

Four awake samples spanning 30 seconds showed RTC, realtime, monotonic and
boottime advancing together. The existing deep-sleep cycle logged entry at
15:47:46 CET and exit at 15:51:49 CET. Afterwards boottime minus monotonic was
239.474 seconds, consistent with recovering the sleep interval. This does
not establish long-sleep accuracy or RTC retention after extended power-off.

## Live diagnostic actions and results

1. A read-only `chronyd -Q -t 15 'server 2.fedora.pool.ntp.org iburst'` probe
   measured the device clock 6,820.900306 seconds slow.
2. Added `server 2.fedora.pool.ntp.org iburst` to the running chronyd through
   chronyc and requested a burst. This is a runtime addition, not an edit to
   `/etc/chrony.conf`. Chrony selected 195.186.1.101, stepped the clock by
   6,820.901007 seconds, and reached normal synchronized operation.
3. The RTC caught up with system time. An explicit `hwclock --systohc --utc`
   also succeeded; this updated `/etc/adjtime` calibration timestamps.
4. Reading the UEFI variable before and after showed its GPS offset changing
   from `0x57f0d47b` to `0x57f0ef20`: exactly 6,821 seconds. Its attributes
   stayed 7 and its other eight payload bytes stayed unchanged. Thus writes
   work during this session; survival across reboot remains to be measured.
5. Enabling dynamic debug was denied by the existing kernel lockdown policy.
   No policy was changed. `surface_aggregator_cdev` is not built, so the
   known Surface SAM RTC read command cannot be checked through that interface.

No reboot, suspend, driver replacement, or permanent NTP configuration edit
was initiated. The temporary public source lasts until chronyd restarts.
The clock correction and RTC write have already happened.

## Prepared patch

`support/chrony-public-pool.patch` fixes the confirmed single-source outage by
retaining the configured local server and restoring the Fedora public pool.
It targets this installation's `/etc/chrony.conf`, not the kernel or immutable
vendor defaults. It is deliberately not installed by the kernel RPM.

Review and apply on the affected device:

```sh
sudo cp -a /etc/chrony.conf /etc/chrony.conf.before-rtc-fix
sudo patch --dry-run -d / -p1 < chrony-public-pool.patch
sudo patch -d / -p1 < chrony-public-pool.patch
sudo systemctl restart chronyd
chronyc sources -v
chronyc tracking
```

This restores correction when networking is available. It is not a claimed
fix for firmware overwriting an RTC offset or for offline clock retention.
No speculative RTC driver change is included.

Validation: the patch applies with zero fuzz to a copy of the device's exact
configuration. The device's chronyd 4.9 parses the patched file successfully
with `chronyd -p -f`, retaining both the local server and public pool, DHCP
sources, `makestep`, and `rtcsync`. The collector ran on both the development
host and the Surface and produced valid JSON, including the Surface UEFI
offset. No full kernel build is needed because no kernel inputs changed.

## Next hardware comparison

Use `sudo python3 scripts/collect-rtc-state.py` before and after a user-ready
reboot, then a controlled extended power-off and a separate suspend cycle.
Capture immediately after boot, before NTP corrects the clock if possible;
the boot journal retains the RTC's initial system-clock setting even if NTP
has already run. Keep an independent UTC reference and record elapsed time.
The collector reads only clocks, the one RTCInfo variable and relevant logs.

The saved pre-reboot measurement at 17:20:34 UTC has RTC and realtime both
1793812834, GPS offset 1475407648, and boot ID
58a28371-1402-4c63-8fe5-4889df188c13. A roughly 6,821-second backward change
after reboot would confirm lost correction. Compare the UEFI offset as well
as RTC time: an offset reset points to firmware/storage persistence, while
a stable offset with missing elapsed time points to the raw counter.
Do not assume SAM owns the clock merely from behavior on other Surface models.

## Reboot follow-up

The next boot, `073104f1-3147-4440-bf82-971318fb8a9a`, reproduced the error.
Before any new clock correction, RTCInfo read back as
`070000007ad4f05788ff010003000000`: GPS offset `0x57f0d47a`
(1475400826), **6,822 seconds below** the saved corrected offset. Attributes
and the other payload bytes were unchanged. The boot RTC set system time to
2026-11-04T19:13:20 UTC. A read-only public NTP probe subsequently measured
the system 6,820.924553 seconds slow. Chronyd again had no usable source.

This confirms rollback of the UEFI correction between the two captures;
loss of elapsed counter time alone does not explain the changed offset.
It does not yet distinguish firmware restoring another clock's value from
a variable write that was acknowledged but not durably stored. The previous
boot also contains a deep suspend from 18:28:17 to 22:04:51 CET between the
captures, so the exact point of rollback (resume, shutdown, or boot) is not
isolated. Chrony reselected the public source after resume without another
large step reported. No new correction or persistent configuration change
was made during this follow-up.

The original claim that a successful RTC write proved persistence was too
strong: success and readback prove only the current runtime variable value.
The NTP patch remains a mitigation, not a fix for this confirmed rollback.
Raw before/after collector output is retained locally under `work/rtc/`.

## Sources

- [Upstream PM8xxx RTC driver](https://github.com/torvalds/linux/blob/master/drivers/rtc/rtc-pm8xxx.c)
- [Chrony configuration](https://chrony-project.org/doc/4.7/chrony.conf.html)
- [SL7 RTC support history](https://github.com/bryce-hoehn/linux-surface-laptop-7/issues/8)

Investigation, collector and configuration patch assisted by GPT-6-Astra via
Codex in T3 Code. No upstream submission or DCO certification is made.
