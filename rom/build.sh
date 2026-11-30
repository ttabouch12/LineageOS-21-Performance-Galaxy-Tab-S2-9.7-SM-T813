#!/bin/bash
# full LOS21 build for gts210vewifi; status -> build_status.txt
S=/mnt/c/Users/Dell/Documents/T813-Tune/build/build_status.txt
cd /root/los21; export USE_CCACHE=1 CCACHE_EXEC=/usr/bin/ccache CCACHE_DIR=/root/.ccache; ccache -M 50G >/dev/null
echo "build start $(date)" >> $S
source build/envsetup.sh >/dev/null 2>&1
breakfast gts210vewifi > /root/breakfast.log 2>&1 || { echo "BREAKFAST FAILED $(tail -5 /root/breakfast.log | tr '\n' ' ')" >> $S; exit 1; }
m -j20 bacon > /root/build.log 2>&1 && echo "BUILD OK $(date) $(ls out/target/product/gts210vewifi/lineage-*.zip)" >> $S || echo "BUILD FAILED $(date): $(grep -E 'FAILED:|error:' /root/build.log | head -5 | tr '\n' ' ' | cut -c1-600)" >> $S
