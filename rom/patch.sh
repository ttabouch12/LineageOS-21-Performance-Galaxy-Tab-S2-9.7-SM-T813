#!/bin/bash
# apply retiredtab LOS21-UL patches (git am / patch), log results
cd /root/los21; P=/root/bm/21/UL-patches-2024; L=/mnt/c/Users/Dell/Documents/T813-Tune/build/patch_status.txt; : > $L
am(){ (cd $1 && git am -q --3way $P/$2 >/dev/null 2>&1 && echo "OK  am $1 $2" || { git am --abort >/dev/null 2>&1; echo "FAIL am $1 $2"; }) >> $L; }
pt(){ (cd $1 && patch -p1 -N --dry-run -s < $2 >/dev/null 2>&1 && patch -p1 -N -s < $2 >/dev/null && echo "OK  patch $1 $(basename $2)" || echo "FAIL patch $1 $(basename $2)") >> $L; }
am packages/modules/Bluetooth packages_modules_Bluetooth-aug-2024.patch
am frameworks/av frameworks-av-sept-2024.patch
am frameworks/base frameworks-base-aug-2024.patch
am frameworks/native frameworks_native_sept-2024.patch
am hardware/interfaces hardware_interfaces-aug-2024.patch
am build/make build-aug-2024.patch
pt vendor/lineage $P/vendor_lineage-nov-2024.diff
pt vendor/lineage $P/vendor_lineage_skip_abi_checks.patch
pt hardware/lineage/interfaces $P/hardware_lineage_interfaces.diff
pt kernel/samsung/msm8976 /root/bm/21/msm8976/kernel_samsung_msm8976.diff
cat $L
