#!/bin/bash
# what the offload needs, checked in the built root filesystem. Run in the build container after verify.sh.
set -u
cd /build/nss; rc=0; ok() { echo "PASS $*"; }; ko() { echo "FAIL $*"; rc=1; }
R=$(ls -d build_dir/target-aarch64*/root-qualcommax | head -1); M=$(ls -d $R/lib/modules/6.*); K=$(ls -d build_dir/target-aarch64*/linux-qualcommax_ipq50xx/linux-6.*/ | head -1)
for m in qca-dwmac-nss qca-nss-drv qca-nss-vlan qca-dsa-nss ecm ath11k ath11k_ahb rtl8365mb; do [ -e $M/$m.ko ] && ok "module $m" || ko "module $m"; done
grep -rlE "^(ath11k|qca-nss|ecm|qca-dwmac|qca-dsa|rtl8367s)" $R/etc/modules.d $R/etc/modules-boot.d 2>/dev/null | grep . && ko "a module above autoloads" || ok "no offload or ath11k module autoloads"
strings -a $M/ath11k.ko | grep -q nss_offload && ok "ath11k has the offload switch" || ko "ath11k offload switch"
ls $R/lib/firmware/qca-nss* && ok "offload firmware" || ko "offload firmware"
grep -E "RTL8365MB_8021Q|TAG_RTL|TAG_8021Q|NET_DSA_REALTEK|^CONFIG_DEVMEM|DEVMEM is not|CPU_FREQ_DEFAULT" $K/.config
grep -q "^# CONFIG_DEVMEM is not set" $K/.config && ok "raw memory device off" || ko "raw memory device"
{ strings -a $K/vmlinux; find $R/lib/modules -name "*.ko" -exec strings -a {} +; } | grep -qx "rtl8365mb-8021q" && ok "switch tagger rtl8365mb-8021q" || ko "switch tagger"
for f in etc/init.d/nss etc/uci-defaults/98-nss-offload etc/uci-defaults/98-deco-offload etc/uci-defaults/99-deco-trial etc/uci-defaults/99-nss-topology usr/sbin/nss-status etc/init.d/trial-guard etc/init.d/boot-guard etc/dropbear/authorized_keys; do [ -s $R/$f ] && ok "$f" || ko "$f"; done
for s in nss trial-guard boot-guard qca-nss-pbuf; do ls $R/etc/rc.d | grep -q "S[0-9]*$s\$" && ok "$s starts at boot" || ko "$s not enabled"; done
ls $R/etc/rc.d | tr "\n" " "; echo
grep -rlE "^-----BEGIN .*PRIVATE" $R/etc $R/root 2>/dev/null | grep . && ko "a private key is in the image" || ok "no private key"
D=/build/x50/tmp/verify-nss/initramfs.dts
[ $(grep -c "pause;" $D) -ge 2 ] && ok "flow control on both switch links" || ko "flow control"
grep -q "nss-common\|qcom,nss" $D && ok "offload cores in the device tree" || ko "offload cores"
exit $rc
