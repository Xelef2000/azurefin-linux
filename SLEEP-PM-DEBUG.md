# Attended suspend diagnostics after v38 failure

Release 2.0.5 retains the exact 2.0.4 GMU/QCE code, enabling only PM_DEBUG
and PM_ADVANCED_DEBUG (PM_SLEEP_DEBUG follows). This is diagnostic support,
not a proposed power or reliability fix. Boot-time automatic suspend tests
and the panic watchdog remain disabled. Normal power policy is unchanged.

The v38 first sleep restored AOSD/CXSD but its second sleep required a forced
restart and lost 9.768 Wh over ~4.514 h including recovery. The last persistent
kernel message is filesystem sync immediately after suspend entry. That does
not identify the failing phase; logging stops during suspend. v37 is restored.

The installed kernel has no /sys/power/pm_test. Enabling this facility allows
an attended test that freezes processes, then a device suspend/resume test,
with the kernel returning after its default five-second test delay before
actual platform sleep. These tests can themselves expose hangs; user must
be present and v37/v34 retained. Repeat each phase before proceeding because
the observed failure occurred on the second suspend. Do not automate a loop
or leave this diagnostic candidate sleeping unattended.

Reference: https://docs.kernel.org/power/basic-pm-debugging.html
The suspend-to-RAM section describes the same test levels as hibernation.

## Gates

- [x] RPM prep/config comparison: only intended debug facilities/version differ.
- [ ] Full aarch64 build and package/signature checks.
- [ ] Signed controlled image, only kernel changes from v37 userspace.
- [ ] Coordinated boot; verify kernel identity and /sys/power/pm_test.
- [ ] Attended freezer test, twice; restore pm_test=none after each invocation.
- [ ] Attended devices test, twice; restore pm_test=none after each invocation.
- [ ] Inspect logs and stop on any failure before deeper tests.

No claim of failure-path coverage from compilation. No PM_TRACE on ARM64,
no arbitrary ramoops memory reservation, no panic watchdog without a verified
persistent storage backend. Do not assume empty pstore excludes a kernel hang.
