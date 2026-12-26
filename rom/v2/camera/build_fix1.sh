#!/bin/bash
cd /root/los21; export LC_ALL=C
source build/envsetup.sh >/dev/null 2>&1; breakfast gts210vewifi > /root/cam_work/bf.log 2>&1 || { echo BREAKFAST_FAILED >> /root/cam_work/st; exit 1; }
renice -n 10 $$ >/dev/null
m -j12 libshims_camera out/target/product/gts210vewifi/system/vendor/lib/hw/camera.msm8952.so > /root/cam_work/mod.log 2>&1 && echo "$(date) FIX1 MODULES OK" >> /root/cam_work/st || echo "$(date) FIX1 MODULES FAILED" >> /root/cam_work/st