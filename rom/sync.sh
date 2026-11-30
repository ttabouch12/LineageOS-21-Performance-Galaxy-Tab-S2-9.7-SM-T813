#!/bin/bash
# LOS21 (LineageOS-UL) + retiredtab msm8976 manifest sync. Log: /root/los21/sync.log, status file on C: for polling.
export PATH=/root/bin:$PATH
S=/mnt/c/Users/Dell/Documents/T813-Tune/build/sync_status.txt
mkdir -p /root/los21 && cd /root/los21
echo "init $(date)" > $S
[ -d .repo ] || repo init -u https://github.com/LineageOS-UL/android.git -b lineage-21.0 --git-lfs --depth=1 --no-clone-bundle >> sync.log 2>&1
mkdir -p .repo/local_manifests; cp /tmp/bm/21/msm8976/msm8976-21.xml .repo/local_manifests/ 2>/dev/null || { cd /tmp && git clone -q --depth 1 https://github.com/retiredtab/LineageOS-build-manifests bm; cp /tmp/bm/21/msm8976/msm8976-21.xml /root/los21/.repo/local_manifests/; cd /root/los21; }
echo "sync start $(date)" >> $S
for i in 1 2 3; do
  repo sync -c -j8 --force-sync --no-clone-bundle --no-tags --optimized-fetch --prune >> sync.log 2>&1 && { echo "SYNC OK try$i $(date) $(du -sh /root/los21 | cut -f1)" >> $S; exit 0; }
  echo "sync try$i failed $(date): $(grep -iE 'error|fatal' sync.log | tail -3 | tr '\n' ' ')" >> $S
done
echo "SYNC FAILED $(date)" >> $S
