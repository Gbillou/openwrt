#!/bin/bash
# reuse-toolchain.sh <from-tree> <to-tree>: copy a finished cross compiler instead of building it again (26 min saved).
# Refuses unless compiler sources, patches and settings are the same. Run in the build container, no build running.
set -euo pipefail
A=$(cd "$1"; pwd) B=$(cd "$2"; pwd); N=toolchain-aarch64_cortex-a53_gcc-15.3.0_musl
# help texts live in the Config files; everything that is compiled must be identical
diff -rq -x "Config*" "$A/toolchain" "$B/toolchain"
diff "$A/include/toolchain-build.mk" "$B/include/toolchain-build.mk"
K="^CONFIG_(GCC|BINUTILS|MUSL|LIBC|GDB|TOOLCHAINOPTS|TARGET_OPTIMIZATION|TARGET_SUFFIX|TARGET_ARCH_PACKAGES|CPU_TYPE|EXTRA_OPTIMIZATION|USE_MUSL|SOFT_FLOAT|ARCH_64BIT|PKG_CC_STACKPROTECTOR|PKG_RELRO|PKG_FORTIFY)"
diff <(grep -E "$K" "$A/.config" | sort) <(grep -E "$K" "$B/.config" | sort)
[ -e "$A/staging_dir/$N/stamp/.toolchain_compile" ] || { echo "source compiler is not finished"; exit 1; }
rm -rf "${B:?}/staging_dir/${N:?}" "${B:?}/build_dir/${N:?}"
mkdir -p "$B/staging_dir" "$B/build_dir/$N"; cp -a "$A/staging_dir/$N" "$B/staging_dir/"
cp -a "$A/build_dir/$N/linux-dev" "$B/build_dir/$N/" 2>/dev/null || true
grep -rIlZ "$A/" "$B/staging_dir/$N" | xargs -0 -r sed -i "s#$A/#$B/#g"
sleep 1; touch "$B/staging_dir/$N/stamp/".*_installed; sleep 1; touch "$B/staging_dir/$N/stamp/.toolchain_compile"
T=$(mktemp -d); printf "#include <stdio.h>\nint main(){puts(\"x\");}" > $T/a.c; export STAGING_DIR=$B/staging_dir
C=$B/staging_dir/$N/bin/aarch64-openwrt-linux-musl-gcc
$C -v $T/a.c -o $T/a 2>$T/log; grep -v ^Configured $T/log | grep -q "$A/" && { echo "still reads the old tree"; exit 1; }
$C -print-sysroot; $C --version | head -1; echo REUSE-OK
