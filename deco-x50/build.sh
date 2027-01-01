#!/bin/bash
# build steps for the X50 image; container-only. FORCE_UNSAFE_CONFIGURE: root inside a rootless container.
set -euo pipefail
export FORCE_UNSAFE_CONFIGURE=1
cd /build/openwrt
[ -d feeds/packages ] || { ./scripts/feeds update -a; }
[ -d package/feeds/packages ] || ./scripts/feeds install -a
cp /build/x50/port/config.seed .config; make defconfig
grep -E "x50|INITRAMFS=|rtl8365mb|wpad|iperf3|ubi-utils|RUST" .config
[ "${SKIP_DL:-}" = 1 ] || { echo "STAGE download $(date +%T)"; make -j10 download; }
echo "STAGE toolchain $(date +%T)"; make -j4 tools/install toolchain/install
echo "STAGE all $(date +%T)"; make -j4 || make -j1 V=s
ls -la bin/targets/qualcommax/ipq50xx
echo "BUILD-OK $(date +%T)"
