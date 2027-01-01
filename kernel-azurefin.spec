%global debug_package %{nil}
%global __brp_strip /bin/true
%global __brp_strip_static_archive /bin/true
%global __brp_strip_comment_note /bin/true
%global _lto_cflags %{nil}
# Retain context tolerance for the imported 7.2 patches.
# Patch failure still aborts preparation; never silently skip a hunk.
%global _default_patch_fuzz 2

Name:           kernel-azurefin
%global source_version 7.4
Version:        7.4
Release:        %{?azurefin_release}%{!?azurefin_release:2.0.16}%{?dist}
Summary:        Surface Laptop 7 13-inch kernel for Azurefin
License:        GPL-2.0-only
URL:            https://github.com/Xelef2000/azurefin-linux
Source0:        https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-%{source_version}.tar.xz
Source1:        config-microsoft-romulus.aarch64
# git archive of upstream v0.15.3, commit a7e4a4dea36187ad3550c797d647bcc50faced42.
Source2:        v4l2loopback-0.15.3.tar.gz
Source3:        azurefin-glink-wake
Patch1:         0001-dma-qcom-gpi-add-qspi.patch
Patch2:         0002-spi-geni-qcom-add-qspi.patch
Patch3:         0003-hid-doc-fix-output-report-description.patch
Patch4:         0004-hid-add-bus-spi.patch
Patch5:         0005-hid-spi-hid-transport-skeleton.patch
Patch6:         0006-hid-spi-hid-layer.patch
Patch7:         0007-hid-spi-hid-protocol.patch
Patch8:         0008-hid-spi-hid-tracing.patch
Patch9:         0009-hid-spi-hid-acpi.patch
Patch10:         0010-hid-spi-hid-devicetree.patch
Patch11:         0011-dt-bindings-hid-over-spi.patch
Patch12:         0012-hid-spi-hid-power-management.patch
Patch13:         0013-hid-spi-hid-panel-follower.patch
Patch14:         0014-hid-spi-hid-full-duplex.patch
Patch15:         0015-arm64-dts-qcom-romulus-add-qspi-touch.patch
Patch16:         0016-wifi-ath12k-disable-rfkill.patch
Patch17:         0017-usb-typec-ps883x-keep-retimer-powered.patch
Patch19:         0019-wifi-ath12k-handle-station-ps-in-vif-cfg.patch
Patch20:         0020-arm64-dts-qcom-hamoa-add-rpmh-stats-qmp.patch
Patch21:         0021-pci-qcom-lower-opp-when-link-is-down.patch
Patch22:         0022-dma-qcom-gpi-match-completions.patch
Patch23:         0023-spi-geni-qcom-preserve-qspi-event-state.patch
Patch24:         0024-dma-qcom-gpi-order-ring-access.patch
Patch30:         0030-arm64-dts-qcom-hamoa-cci.patch
Patch31:         0031-arm64-dts-qcom-hamoa-camss.patch
Patch32:         0032-arm64-dts-qcom-romulus-camera.patch

Patch34:        0034-arm64-dts-qcom-romulus-upstream-camera-graph.patch
Patch35:        0035-qcom-scm-storage-readonly-experiment.patch
Patch36:        0036-asoc-lpass-wsa-runtime-clock-sleep.patch
Patch37:        0037-crypto-qce-make-algorithms-opt-in.patch
Patch38:        0038-crypto-qce-enable-power-management.patch
Patch39:        0039-qcom-pmic-glink-rtc-client.patch
Patch40:        0040-rtc-qcom-glink.patch
Patch41:        0041-probe-cleanup.patch
Patch42:        0042-read-only-timer-probe.patch
Patch43:        0043-legacy-relative-alarm.patch
Patch44:        0044-firmware-readback.patch

Patch45:        0045-glink-edge-wakeup.patch
Patch46:        0046-romulus13-microphones.patch

ExclusiveArch:  aarch64
BuildRequires:  clang >= 22
BuildRequires:  llvm
BuildRequires:  lld
BuildRequires:  rust >= 1.97
BuildRequires:  rust-src
BuildRequires:  rustfmt
BuildRequires:  bindgen-cli
BuildRequires:  make gcc binutils bc bison flex perl python3
BuildRequires:  openssl openssl-devel elfutils-libelf-devel dwarves
BuildRequires:  kmod findutils diffutils zstd rsync cpio
Provides:       kernel = %{version}-%{release}
Provides:       kernel-core = %{version}-%{release}
Requires:       kmod

%description
Experimental upstream Linux 7.4 kernel, ported from the working Azurefin
7.2 kernel and its pmOS 7.2-r14 patch set.
Includes SPI-HID/GPI fixes, charging/USB, Wi-Fi and battery reporting work.
For bootc image assembly only: initramfs and bootloader configuration belong
to the image build. This package does not modify the running bootloader.

%prep
%autosetup -n linux-%{source_version} -p1
echo '26b83ab787ead3a9381c555453e3e5f72d212fc581c2dcac85e061b4cddf0f80  %{SOURCE2}' | sha256sum --check
tar -xf %{SOURCE2}
cp %{SOURCE1} .config
# Preserve the hardware baseline; only change release identity and add the
# filesystem integrity facility used by modern image-based installations.
scripts/config --set-str LOCALVERSION "-azurefin.%{release}"
scripts/config --disable LOCALVERSION_AUTO --enable FS_VERITY
scripts/config --module VIDEO_OV02C10 --module PHY_QCOM_MIPI_CSI2
scripts/config --enable MTD --module MTD_QCOM_SCM_STORAGE
scripts/config --module RTC_DRV_QCOM_GLINK
make ARCH=arm64 LLVM=1 olddefconfig

%build
unset LDFLAGS CFLAGS CXXFLAGS
make ARCH=arm64 LLVM=1 %{?_smp_mflags} \
    KBUILD_BUILD_USER=azurefin KBUILD_BUILD_HOST=copr \
    KBUILD_BUILD_VERSION=1 Image modules dtbs
# Build against this exact kernel and sign during modules_install below.
make ARCH=arm64 LLVM=1 %{?_smp_mflags} M="$PWD/v4l2loopback-0.15.3" modules

%install
install -Dm0755 %{SOURCE3} %{buildroot}/usr/lib/systemd/system-sleep/azurefin-glink-wake
kver=$(make -s ARCH=arm64 LLVM=1 kernelrelease)
make ARCH=arm64 LLVM=1 INSTALL_MOD_PATH=%{buildroot}/usr \
    INSTALL_MOD_STRIP=1 modules_install
make ARCH=arm64 LLVM=1 M="$PWD/v4l2loopback-0.15.3" \
    INSTALL_MOD_PATH=%{buildroot}/usr INSTALL_MOD_STRIP=1 modules_install
# bootc's canonical kernel/initramfs location, not mutable /boot.
install -m0644 arch/arm64/boot/Image %{buildroot}/usr/lib/modules/"$kver"/vmlinuz
install -m0644 .config %{buildroot}/usr/lib/modules/"$kver"/config
install -m0644 System.map %{buildroot}/usr/lib/modules/"$kver"/System.map
make ARCH=arm64 LLVM=1 \
    INSTALL_DTBS_PATH=%{buildroot}/usr/lib/modules/"$kver"/dtb dtbs_install
rm -f %{buildroot}/usr/lib/modules/"$kver"/build \
      %{buildroot}/usr/lib/modules/"$kver"/source
depmod -b %{buildroot}/usr "$kver"

%check
grep -qx CONFIG_RPMSG_QCOM_GLINK_SMEM=m .config
test -s drivers/rpmsg/qcom_glink_smem.ko
bash -n %{SOURCE3}
kver=$(make -s ARCH=arm64 LLVM=1 kernelrelease)
loopback=$(find %{buildroot}/usr/lib/modules/"$kver" -name 'v4l2loopback.ko*' -print -quit)
test -n "$loopback"
test -n "$(modinfo -F signer "$loopback")"
test "$(modinfo -F vermagic "$loopback" | cut -d' ' -f1)" = "$kver"
grep -qx CONFIG_RTC_DRV_QCOM_GLINK=m .config
test -s drivers/rtc/rtc-qcom-glink.ko
test -n "$(find %{buildroot}/usr/lib/modules/"$kver" -name 'rtc-qcom-glink.ko*' -print -quit)"
# QCE must bind so interconnect providers can finish sync_state; algorithms
# remain opt-in (false by default) in the upstream power-management fix.
grep -qx CONFIG_CRYPTO_DEV_QCE=m .config
test -s drivers/crypto/qce/qcrypto.ko
grep -qx 'static bool do_register_algos;' drivers/crypto/qce/core.c
grep -Fq 'module_param(do_register_algos, bool, 0444);' drivers/crypto/qce/core.c
qcrypto=$(find %{buildroot}/usr/lib/modules/"$kver" -name 'qcrypto.ko*' -print -quit)
test -n "$qcrypto"
test -n "$(modinfo -F signer "$qcrypto")"
grep -qx CONFIG_MODULE_SIG_ALL=y .config
grep -qx 'CONFIG_EXTRA_FIRMWARE=""' .config
test ! -d %{buildroot}/usr/lib/firmware
grep -qx CONFIG_SECURITY_SELINUX=y .config
grep -qx CONFIG_EFI_STUB=y .config
grep -qx CONFIG_HOTPLUG_PCI_PCIE=y .config
grep -qx CONFIG_FS_VERITY=y .config
grep -qx CONFIG_MTD_QCOM_SCM_STORAGE=m .config
test -s drivers/mtd/devices/qcom_scm_storage.ko
# This experiment must never acquire mutation capabilities.
! grep -Eq 'MTD_WRITEABLE|\._(write|erase)[[:space:]]*=' drivers/mtd/devices/qcom_scm_storage.c
! grep -Eq 'QCOM_SCM_STORAGE_(WRITE|ERASE|INIT|DEINIT)' include/linux/firmware/qcom/qcom_scm.h
grep -qx CONFIG_VIDEO_OV02C10=m .config
grep -qx CONFIG_PHY_QCOM_MIPI_CSI2=m .config
# Firewalld's inet-family IPv6 reverse-path filter requires this module;
# separate IPv4/IPv6 FIB modules do not provide the inet expression.
grep -qx CONFIG_NFT_FIB_INET=m .config
test -s net/netfilter/nft_fib_inet.ko
# FedoraWorkstation enables samba-client, including its NetBIOS helper.
grep -qx CONFIG_NF_CONNTRACK_NETBIOS_NS=m .config
test -s net/netfilter/nf_conntrack_netbios_ns.ko
test -s arch/arm64/boot/dts/qcom/x1e80100-microsoft-romulus13.dtb
test -s arch/arm64/boot/Image
# Retain the machine driver's upstream amplifier limits, independent of UCM.
grep -Fq 'snd_soc_limit_volume(card, "WSA WSA_RX0 Digital Volume", 81);' sound/soc/qcom/x1e80100.c
grep -Fq 'snd_soc_limit_volume(card, "WSA WSA_RX1 Digital Volume", 81);' sound/soc/qcom/x1e80100.c
grep -Fq 'snd_soc_limit_volume(card, "SpkrLeft PA Volume", 6);' sound/soc/qcom/x1e80100.c
grep -Fq 'snd_soc_limit_volume(card, "SpkrRight PA Volume", 6);' sound/soc/qcom/x1e80100.c

%files
/usr/lib/systemd/system-sleep/azurefin-glink-wake
%license COPYING LICENSES/preferred/GPL-2.0
/usr/lib/modules/*

%changelog
* Tue Dec 22 2026 Azurefin contributors - 7.4-2.0.16
- Rebase sleep and RTC work onto 7.4 and add Romulus13 charger wake and DMIC fixes

* Mon Nov 02 2026 Felix <felix@niederer.dev> - 7.4~rc1-1
- Port the working 7.2 stack to upstream 7.4-rc1
- Adapt QSPI resource callbacks and camera PHY graph bindings

* Fri Sep 18 2026 Felix <felix@niederer.dev> - 7.2-1
- Port pmOS Romulus 7.2-r14 baseline to a bootc kernel RPM
