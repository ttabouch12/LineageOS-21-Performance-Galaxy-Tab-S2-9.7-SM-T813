#!/system/bin/sh
MODDIR=${0%/*}
F=$MODDIR/system/vendor/firmware/wlan/qca_cld/WCNSS_qcom_cfg.ini
chcon u:object_r:firmware_file:s0 $F
mount -o bind $F /system/vendor/firmware/wlan/qca_cld/WCNSS_qcom_cfg.ini
# v12: Galaxy S23 spoof removed (made TikTok run 2 ByteDance software-decoder threads; no measured gain)
