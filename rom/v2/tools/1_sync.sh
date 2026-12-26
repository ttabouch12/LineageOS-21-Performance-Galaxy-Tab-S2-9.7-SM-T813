#!/bin/bash
# T813 LOS21 rebuild (Dec 2026): deps -> manifests -> sync -> retiredtab patches. Status: build2/status.txt
B=/path/to/T813-Tune; S=$B/build2/status.txt
export PATH=/root/bin:$PATH
echo "deps $(date)" > $S
apt-get update -qq >/dev/null 2>&1
bash $B/build/deps.sh > /root/deps.log 2>&1; bash $B/build/deps2.sh >> /root/deps.log 2>&1
tail -3 /root/deps.log >> $S
git config --global http.postBuffer 524288000
[ -d /root/bm ] || git clone -q --depth 1 https://github.com/retiredtab/LineageOS-build-manifests /root/bm || { echo "BM CLONE FAILED" >> $S; exit 1; }
mkdir -p /root/los21 && cd /root/los21
[ -d .repo/manifests ] || repo init -u https://github.com/LineageOS-UL/android.git -b lineage-21.0 --git-lfs --depth=1 --no-clone-bundle -g default,-darwin >> /root/sync.log 2>&1 || { echo "INIT FAILED" >> $S; exit 1; }
mkdir -p .repo/local_manifests; cp /root/bm/21/msm8976/msm8976-21.xml .repo/local_manifests/
(cd .repo/manifests && patch -p1 -N -s < /root/bm/21/UL-patches-2024/mar-mani-2025.diff && echo "manifest diff OK" || echo "manifest diff partial (same as Nov build)") >> $S 2>&1
echo "sync start $(date)" >> $S
ok=0
for i in 1 2 3 4; do
  repo sync -c -j8 --force-sync --no-clone-bundle --no-tags --optimized-fetch >> /root/sync.log 2>&1 && { ok=1; break; }
  echo "sync try$i failed $(date): $(grep -iE '^error|fatal' /root/sync.log | tail -2 | tr '\n' ' ' | cut -c1-300)" >> $S
done
[ $ok = 1 ] && echo "SYNC OK $(date) $(du -sh /root/los21 | cut -f1)" >> $S || { echo "SYNC FAILED $(date)" >> $S; exit 1; }
bash $B/build/patch.sh >> $S 2>&1
echo "TREE READY $(date)" >> $S