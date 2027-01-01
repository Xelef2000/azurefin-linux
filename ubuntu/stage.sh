#!/bin/bash
set -euo pipefail
cd /src/work/ubuntu/BUILD/kernel-azurefin-7.4-build/linux-7.4
export ARCH=arm64 LLVM=1
k=$(cat include/config/kernel.release)
root=/src/work/ubuntu/pkg
mods=$root/usr/lib/modules/$k
rm -rf "$root"
export INSTALL_MOD_PATH="$root/usr" INSTALL_MOD_STRIP=1
make -j"${JOBS:-14}" modules_install
make M="$PWD/v4l2loopback-0.15.3" modules_install
rm -f "$mods/build" "$mods/source"
depmod -b "$root/usr" -e -F System.map "$k" 2> "$root/depmod.log"
if [[ -s $root/depmod.log ]]; then cat "$root/depmod.log"; exit 1; fi
rm "$root/depmod.log"
for name in nvme phy_qcom_qmp_pcie spi_hid_of rtc_qcom_glink qcom_glink_smem v4l2loopback qcrypto; do
    file=$(modinfo -b "$root/usr" -k "$k" -n "$name")
    [[ $(modinfo -F vermagic "$file") == "$k "* ]]
    [[ -n $(modinfo -F signer "$file") ]]
done
# depmod indices belong to the target's kmod.
rm -f "$mods"/modules.{alias,dep,devname,softdep,symbols,weakdep,*.bin}
install -Dm600 arch/arm64/boot/Image "$root/boot/vmlinuz-$k"
install -m600 System.map "$root/boot/System.map-$k"
install -m644 .config "$root/boot/config-$k"
dtb=qcom/x1e80100-microsoft-romulus13.dtb
install -Dm644 "arch/arm64/boot/dts/$dtb" "$root/usr/lib/linux-image-$k/$dtb"
install -Dm644 "arch/arm64/boot/dts/$dtb" "$root/boot/romulus13-$k.dtb"
install -Dm644 LICENSES/preferred/GPL-2.0 "$root/usr/share/doc/linux-image-$k/copyright"
install -m644 /src/SOURCES/azurefin-glink-wake "$root/usr/share/doc/linux-image-$k/"
conf="$root/usr/lib/dracut/dracut.conf.d/50-$k.conf"
mkdir -p "${conf%/*}"
cat > "$conf" <<END
if [[ \$kernel == $k ]]; then
    add_drivers+=" nvme phy_qcom_qmp_pcie gpi spi_geni_qcom spi_hid_of hid_generic i2c_qcom_geni i2c_hid_of qcom_cpucp_mbox "
    add_drivers+=" msm leds_qcom_lpg qcom_pbs nvmem_qcom_spmi_sdam qrtr qrtr_smd qcom_q6v5_pas qcom_pd_mapper pmic_glink "
fi
END
