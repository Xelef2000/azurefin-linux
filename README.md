# Azurefin kernel

Experimental Surface Laptop 7 **13-inch** kernel RPM for Fedora 44 aarch64.
Imported from pmaports commit `1ff232fcf1659952054ac0384dfc0e0b83041aa6`
(`linux-microsoft-romulus` 7.2-r14). All 24 patches and the baseline config
are retained verbatim in SOURCES; the spec changes the release suffix and
enables FS_VERITY during preparation. No PSR or CPU-parking experiments are added.

Revision 2 adds experimental OV02C10 camera enablement: CAMCC/CCI/CAMSS
device-tree definitions, the Qualcomm MIPI CSI2 PHY backport and CAMSS PHY API
support, and the Romulus sensor wiring. The OV02C10 and CSI2 PHY modules are
enabled in the spec; the imported pmOS config and patches remain unchanged.
The new patches retain their upstream authorship. Patches 25–31 come from
[ELLX-Kernel](https://github.com/ProgrammerIn-wonderland/ELLX-Kernel), with
their exact commit IDs in the patch headers; patch 32 comes from
[the Surface camera work](https://github.com/bryce-hoehn/linux-surface-laptop-7/issues/4#issuecomment-4209934103).
Patch 33 preserves SM6350's legacy PHY behaviour and removes an unused variable.

Local validation: the Romulus13 DTB, OV02C10, CSI2 PHY and CAMSS objects compile
against 7.2. The full Fedora 44 aarch64 RPM build passed in
[COPR build 11084274](https://copr.fedorainfracloud.org/coprs/build/11084274).
Basic on-device capture was confirmed on 2026-10-06. One boot lacked battery
readings and audio: the battery getters returned EAGAIN while the power-service
ready state was absent. Reloading qcom_pd_mapper did not recover it; a reboot
restored battery, USB-C power reporting and audio while camera capture still
worked. Treat this as an unresolved intermittent startup issue, not a fixed
regression or proof that the camera patch caused it. Failed/recovered logs are
retained locally under mss7/images/romulus-camera.QWlvAp0x/.
Colour/flicker tuning and the libcamera sensor tuning patches are deliberately
deferred. The camera indicator still needs verification before declaring
camera support complete. No camera capture is started automatically.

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
