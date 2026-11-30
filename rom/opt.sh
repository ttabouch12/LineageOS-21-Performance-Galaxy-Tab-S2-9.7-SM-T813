#!/bin/bash
# T813 optimizations in device tree (idempotent)
cd /root/los21/device/samsung/msm8976-common
M=$(ls *.mk | grep -E '^(msm8976|common|device)' | head -1); echo "device mk: $M"
grep -q 'qcom/wlan/legacy' $M && sed -i '/T813TUNE/,$d' $M
grep -q 'usap_pool' $M && sed -i '/--- T813TUNE/,$d' $M
grep -q T813TUNE $M || cat >> $M <<'MK'

# --- T813TUNE optimizations ---
# JIT profiles (ROM lacked it -> no profile-guided compilation for any app)
PRODUCT_PRODUCT_PROPERTIES += dalvik.vm.usejitprofiles=true
# Precompile UI-critical apps fully (launcher could not be compiled at runtime)
PRODUCT_DEXPREOPT_SPEED_APPS += SystemUI TrebuchetQuickStep Settings LatinIME
PRODUCT_SYSTEM_SERVER_COMPILER_FILTER := speed
PRODUCT_ALWAYS_PREOPT_EXTRACTED_APK := true
DONT_DEXPREOPT_PREBUILTS := false
MK
tail -9 $M
B=BoardConfigCommon.mk
grep -q "soong_config_set,wifi,board_wlan_device" $B || printf '\n# T813TUNE: export WLAN device to Soong (A14 libwifi-hal-qcom wrapper)\n$(call soong_config_set,wifi,board_wlan_device,$(BOARD_WLAN_DEVICE))\n' >> $B
tail -2 $B
