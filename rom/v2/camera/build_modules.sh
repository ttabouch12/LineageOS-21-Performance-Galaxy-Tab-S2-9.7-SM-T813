#!/bin/bash
# camera modules only
cd /root/los21; export LC_ALL=C; L=/root/cam_work/mod.log
source build/envsetup.sh >/dev/null 2>&1
breakfast gts210vewifi > /root/cam_work/bf.log 2>&1 || { echo BREAKFAST_FAILED >> /root/cam_work/st; exit 1; }
renice -n 10 $$ >/dev/null
m -j12 android.hardware.camera.provider@2.4-service android.hardware.camera.provider@2.4-impl libshims_camera Aperture selinux_policy vendor_manifest.xml > $L 2>&1 && echo "$(date) MODULES OK" >> /root/cam_work/st || echo "$(date) MODULES FAILED" >> /root/cam_work/st