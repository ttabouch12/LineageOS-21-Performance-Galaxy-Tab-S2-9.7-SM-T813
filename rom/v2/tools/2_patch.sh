#!/bin/bash
# T813 Dec-2026 build: ALL retiredtab patches (v1.0 missed 4) + our opts. Stops on a missing critical change.
B=/path/to/T813-Tune; S=$B/build2/status.txt; T=/root/los21; D=/root/bm/21/msm8976
cd $T || exit 1
say(){ echo "$(date +%H:%M) $*" | tee -a $S; }
die(){ say "STOP: $*"; exit 1; }
pt(){ ( cd $1 && if patch -p1 -N --dry-run -s < $2 >/dev/null 2>&1; then patch -p1 -N -s < $2 && echo "OK patch $1"; elif patch -p1 -R --dry-run -s < $2 >/dev/null 2>&1; then echo "ALREADY $1"; else echo "FAIL patch $1 $(basename $2)"; fi ) | tee -a $S; }
say "device patches"
pt hardware/qcom-caf/msm8952/display $D/hardware_qcom-caf_msm8952_display.diff
pt hardware/qcom-caf/wlan $D/hardware_qcom-caf_wlan.diff
pt build/make $D/build_make.diff
pt system/apex $D/system_apex.diff
pt kernel/samsung/msm8976 $D/kernel-jan-2025.diff
# critical: video buffers (gralloc camera heap)
grep -q 'comment out ionHeapId' hardware/qcom-caf/msm8952/display/libgralloc/alloc_controller.cpp || die "display patch missing"
grep -q 'Comment this out' system/apex/apexd/apexd_loop.cpp || die "apexd patch missing"
# earlier build fixes
bash $B/build/opt.sh >/dev/null; bash $B/build/wififix.sh >> /root/patch2.log 2>&1; bash $B/build/memfdver.sh >> /root/patch2.log 2>&1; bash $B/build/rfsfix.sh >> /root/patch2.log 2>&1
grep -q 'IsKernelVersionAtLeast(3, 10)' art/libartbase/base/utils.cc || die "JIT zygote gate patch missing"
grep -q 'kRequiredMinor = 10' art/libartbase/base/memfd.cc || die "JIT memfd patch missing"
# --- new opts ---
C=device/samsung/msm8976-common; BC=$C/BoardConfigCommon.mk
sed -i 's/^TARGET_CPU_VARIANT := generic/TARGET_CPU_VARIANT := cortex-a72/; s/^TARGET_2ND_CPU_VARIANT := generic/TARGET_2ND_CPU_VARIANT := cortex-a72/' $BC
sed -i 's/^WITH_DEXPREOPT_BOOT_IMG_AND_SYSTEM_SERVER_ONLY ?= true/WITH_DEXPREOPT_BOOT_IMG_AND_SYSTEM_SERVER_ONLY := false/' $BC
grep -q 'T813TUNE: jemalloc' $BC || printf '\n# T813TUNE: jemalloc instead of Scudo (3 GB RAM, faster small allocations)\nMALLOC_SVELTE := true\n' >> $BC
sed -i 's/^debug.hwui.profile=true/debug.hwui.profile=false/' $C/system.prop
grep -nE 'CPU_VARIANT|SYSTEM_SERVER_ONLY|MALLOC_SVELTE' $BC >> $S; grep -n 'hwui.profile' $C/system.prop >> $S
echo "-- toolchain facts"; grep -n 'cortex-a72' build/soong/cc/config/arm64_device.go build/soong/cc/config/arm_device.go | head; grep -n '843419' -B3 build/soong/cc/config/arm64_device.go | head -20
grep -rn 'MALLOC_SVELTE\|Malloc_not_svelte' build/make/core build/soong/android/variable.go | head; grep -n 'svelte\|ARENAS' -A4 external/jemalloc_new/Android.bp | head -30
say "PATCHES DONE"