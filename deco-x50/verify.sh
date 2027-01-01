#!/bin/bash
# Check built images against what the X50's stock U-Boot needs. Run in the build container.
set -uo pipefail
cd /build/nss; O=bin/targets/qualcommax/ipq50xx; W=/build/x50/tmp/verify-nss; mkdir -p $W; rc=0
ok() { echo "PASS $*"; }; ko() { echo "FAIL $*"; rc=1; }
DI=$(ls staging_dir/host/bin/dumpimage build_dir/host/u-boot-*/tools/dumpimage 2>/dev/null | head -1)
DTC=$(ls build_dir/target-*/linux-qualcommax_ipq50xx/linux-6.*/scripts/dtc/dtc | head -1)
check_fit() { # fit tag
  local f=$1 t=$2 l; l=$($DI -l "$f"); echo "$l" > $W/$t.txt
  grep -q "Configuration 0 (config@mp03.3)" <<<"$l" && ok "$t: configuration config@mp03.3" || ko "$t: configuration"
  $DI -T flat_dt -p 0 -o $W/$t.k "$f" >/dev/null; $DI -T flat_dt -p 1 -o $W/$t.dtb "$f" >/dev/null
  local la; la=$(grep -m1 'Load Address' <<<"$l" | awk '{print $3}')
  python3 -I - $W/$t.k "$la" $t <<'P' || rc=1
import lzma,sys,struct
raw=open(sys.argv[1],'rb').read(); la=int(sys.argv[2],16); t=sys.argv[3]
img=lzma.LZMADecompressor(format=lzma.FORMAT_ALONE).decompress(raw) if raw[56:60]!=b'ARMd' else raw
memsz=struct.unpack('<Q',img[16:24])[0]; end=la+len(img)
bad=not(img[56:60]==b'ARMd' and end<=0x44000000 and len(img)<=0x4000000)
print('FAIL' if bad else 'PASS',f'{t}: Image {len(img)/2**20:.1f} MiB at {la:#x}, ends {end:#x} (must stay below 0x44000000), in-memory size {memsz/2**20:.1f} MiB')
sys.exit(bad)
P
  $DTC -q -I dtb -O dts -o $W/$t.dts $W/$t.dtb
  grep -q 'tplink,deco-x50-v1-2' $W/$t.dts && ok "$t: device tree is the X50" || ko "$t: device tree"
}
size() { [ "$(stat -c %s "$1")" -le $2 ] && ok "$(basename $1) $(stat -c %s $1) <= $2" || ko "$(basename $1) too big"; }
I=$(ls $O/*x50*initramfs-uImage.itb); U=$(ls $O/*x50*initramfs-factory.ubi); F=$(ls $O/*x50*squashfs-factory.ubi); S=$(ls $O/*x50*squashfs-sysupgrade.bin)
check_fit "$I" initramfs
size "$U" 44040192; size "$F" 44040192
mkdir -p $W/su; tar xf "$S" -C $W/su; check_fit "$(find $W/su -name kernel)" sysupgrade
python3 -I /build/x50/port/ubivol.py "$U" "$F"
# the root filesystem that goes into both images: each radio needs its firmware and our board data
R=$(ls -d build_dir/target-aarch64*/root-qualcommax | head -1)
for x in "IPQ5018 x50-DE-hw1.b24" "QCN6122 x50-DE.b60"; do set -- $x
  python3 -I - "$R/lib/firmware/ath11k/$1/hw1.0/board-2.bin" "/build/x50/port/bdf/$2" "$1" <<'P' || rc=1
import sys,os
b,d,t=sys.argv[1:]; good=os.path.exists(b) and open(d,'rb').read() in open(b,'rb').read() and b'variant=TP-Link-Deco-X50-v1.2' in open(b,'rb').read()
print('PASS' if good else 'FAIL',f'{t}: board-2.bin holds the stock board data'); sys.exit(not good)
P
done
[ -e $R/lib/firmware/ath11k/IPQ5018/hw1.0/q6_fw.mdt ] && [ -e $R/lib/firmware/ath11k/QCN6122/hw1.0/m3_fw.mdt ] && ok "radio firmware present" || ko "radio firmware"
grep -aq RTL8367S-VB $R/lib/modules/*/rtl8365mb.ko && ok "switch driver knows RTL8367S-VB" || ko "switch driver"
sha256sum "$I" "$U" "$F" "$S"
exit $rc
