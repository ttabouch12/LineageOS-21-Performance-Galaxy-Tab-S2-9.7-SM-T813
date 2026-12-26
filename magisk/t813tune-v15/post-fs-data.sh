#!/system/bin/sh
MODDIR=${0%/*}
F=$MODDIR/system/vendor/firmware/wlan/qca_cld/WCNSS_qcom_cfg.ini
chcon u:object_r:firmware_file:s0 $F
mount -o bind $F /system/vendor/firmware/wlan/qca_cld/WCNSS_qcom_cfg.ini
# v12: Galaxy S23 spoof removed (made TikTok run 2 ByteDance software-decoder threads; no measured gain)
# v14: software video decoders may load the vendor gralloc (needed on ROMs without the fix); this tablet has no Magisk preinit partition, so sepolicy.rule is applied here
MP=/data/adb/magisk/magiskpolicy; [ -x $MP ] && { $MP --live 'allow mediaswcodec vendor_file file { read open getattr execute map }'; $MP --live --apply $MODDIR/sepolicy.rule; }
# v14: QCA6174 + 802.11w (PMF optional) = no packet aggregation: 30 Mbps instead of 250+. pmf=0 globally (owner approved);
# networks that REQUIRE PMF (WPA3) still set it per network. Applied before Wi-Fi starts; survives ROM updates.
C=/data/vendor/wifi/wpa/wpa_supplicant.conf; [ -f $C ] && sed -i 's/^pmf=1/pmf=0/' $C
T=/system/vendor/etc/wifi/wpa_supplicant.conf; if grep -q '^pmf=1' $T; then sed 's/^pmf=1/pmf=0/' $T > $MODDIR/wpa_supplicant.conf; chown 0:0 $MODDIR/wpa_supplicant.conf; chmod 644 $MODDIR/wpa_supplicant.conf; chcon u:object_r:vendor_configs_file:s0 $MODDIR/wpa_supplicant.conf; mount -o bind $MODDIR/wpa_supplicant.conf $T; fi