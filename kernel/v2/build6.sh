#!/bin/bash
# reproduce ROM kernel exactly: commit 40e9c5de + jan-2025 patch + ROM's own /proc/config.gz
set -e; cd /w/src; git checkout -q -f 40e9c5de; git clean -fdq
git apply /out/kernel/rt_patches/21-msm8976_kernel-jan-2025.diff && echo "patch applied cleanly"
git config core.abbrev 8
for f in /out/kernel/patches/*.sh ${DBG:+/out/kernel/patches_dbg/*.sh}; do bash $f || exit 1; done
export ARCH=arm64 CROSS_COMPILE=/w/gcc49/bin/aarch64-linux-android-
export KCFLAGS="${KCF}"
export KBUILD_BUILD_USER=l KBUILD_BUILD_HOST=790 KBUILD_BUILD_VERSION=34 KBUILD_BUILD_TIMESTAMP="Mon Oct 5 16:08:28 MDT 2026"
O=/w/out6; rm -rf $O; mkdir -p $O; cp /out/kernel/${CFG:-los21_rom.config} $O/.config
[ -n "$OPT" ] && { . /out/kernel/$OPT; echo "applied $OPT"; }
make O=$O olddefconfig >/dev/null 2>&1
diff <(grep -v '^#' /out/kernel/${CFG:-los21_rom.config} | grep . | sort) <(grep -v '^#' $O/.config | grep . | sort) | head -20 || true
make O=$O -j$(nproc) > /out/kernel/build6.log 2>&1 || { tail -30 /out/kernel/build6.log; exit 1; }
strings $O/vmlinux | grep -m1 "Linux version"
cp $O/arch/arm64/boot/Image.gz /out/kernel/Image.gz.${KB:-b6}; cp $O/System.map /out/kernel/symdiff/${KB:-b6}_System.map; cp $O/.config /out/kernel/config.${KB:-b6}
