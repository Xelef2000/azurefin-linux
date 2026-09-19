# Tagged release automation

Publishing a GitHub release with a tag such as `v0.1.0` runs
`.github/workflows/release-copr.yml`. Drafts and plain tag pushes do not run it.
Prereleases run when published too. The tag must point to a commit containing
the workflow; for the initial release select the testing/romulus-port branch.

## One-time setup

Set the repository Actions secret **COPR_CONFIG** to the complete COPR API
configuration. Use a dedicated COPR credential if practical. Never put it in
a file tracked by Git. This workflow checks that it authenticates as xelef2000.

The existing COPR projects must already exist with fedora-44-aarch64 enabled.
The workflow does not create or change projects.

## Release numbering

The source version remains in each RPM spec. Tag v0.1.0 sets the RPM Release
to 1.0.1.0.fc44 (the leading 1 keeps it newer than initial local release 1).
Use increasing numeric vMAJOR.MINOR.PATCH tags. This allows packaging-only
releases without inventing a new upstream kernel/IPTSD version.

CI builds checksum-verified SRPMs in Fedora 44, retains them as Actions artifacts,
and submits them to COPR. The job summary contains build URLs. A green Actions
job means **submission succeeded**, not that COPR finished compiling successfully.
Check the COPR result before updating Azurefin's image package pins.

Re-running a published release submits another build with the same RPM version;
avoid reruns once that version has been consumed. Publish a new tag for fixes.
No automatic latest/stable image promotion or Surface deployment occurs.
