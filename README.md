# Azurefin kernel

Experimental Surface Laptop 7 **13-inch** kernel RPM for Fedora 44 aarch64.
Imported from pmaports commit `1ff232fcf1659952054ac0384dfc0e0b83041aa6`
(`linux-microsoft-romulus` 7.2-r14). All 24 patches and the baseline config
are retained verbatim in SOURCES; the spec changes the release suffix and
enables FS_VERITY during preparation. No PSR or CPU-parking experiments are added.

COPR: https://copr.fedorainfracloud.org/coprs/xelef2000/azurefin-kernel/

## Build

Run `bash scripts/make-srpm.sh` to download and verify the pinned kernel
source and build a source RPM. Set `KERNEL_SOURCE` to an existing 7.2 source
archive to avoid downloading it. The source archive is verified in either case.
Build the resulting SRPM in Fedora 44 aarch64 (COPR or mock); native host
compilation is not required for SRPM generation.

The kernel RPM deliberately does not run kernel-install or dracut scriptlets.
The Azurefin image must install it, generate a generic initramfs including the
Romulus firmware and input/display dependencies, and arrange DTB selection.
Secure Boot signing, FDE boot and physical device operation are not validated.

The PCIe hotplug option is inherited from the current pmOS sleep experiment;
this is not a claim that suspend battery drain is solved.
