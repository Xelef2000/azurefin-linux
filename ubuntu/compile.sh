#!/bin/bash
set -euo pipefail
cd /src
rpmbuild -bp --target aarch64 --nodeps --define '_topdir /src/work/ubuntu' kernel-azurefin.spec
cd work/ubuntu/BUILD/kernel-azurefin-7.4-build/linux-7.4
export ARCH=arm64 LLVM=1 KBUILD_BUILD_USER=azurefin KBUILD_BUILD_HOST=ubuntu KBUILD_BUILD_VERSION=1
scripts/config --set-str LOCALVERSION "-azurefin-2.0.16-ubuntu1" \
    -e SECURITY_APPARMOR -d DEFAULT_SECURITY_SELINUX -e DEFAULT_SECURITY_APPARMOR \
    --set-str LSM "landlock,lockdown,yama,loadpin,safesetid,apparmor,selinux,smack,tomoyo,ipe,bpf"
make olddefconfig
grep -qx CONFIG_SECURITY_APPARMOR=y .config
grep -q '^CONFIG_LSM=".*apparmor,' .config
make -j"${JOBS:-14}" Image modules qcom/x1e80100-microsoft-romulus13.dtb
make -j"${JOBS:-14}" M="$PWD/v4l2loopback-0.15.3" modules
