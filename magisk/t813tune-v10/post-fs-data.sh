#!/system/bin/sh
MODDIR=${0%/*}
F=$MODDIR/system/vendor/firmware/wlan/qca_cld/WCNSS_qcom_cfg.ini
chcon u:object_r:firmware_file:s0 $F
mount -o bind $F /system/vendor/firmware/wlan/qca_cld/WCNSS_qcom_cfg.ini
# v10c: identify as Galaxy S23 (owner: TikTok feels faster). Identity props only; ro.board.platform untouched (EGL loader uses it).
for k in ro.product.model ro.product.system.model ro.product.vendor.model ro.product.odm.model ro.product.product.model ro.product.system_ext.model; do resetprop -n $k SM-S911B; done
resetprop -n ro.product.brand samsung; resetprop -n ro.product.manufacturer samsung
resetprop -n ro.product.device dm1q; resetprop -n ro.product.name dm1qxxx
