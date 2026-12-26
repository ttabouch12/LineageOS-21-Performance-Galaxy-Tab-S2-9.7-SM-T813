#!/bin/bash
B=/path/to/T813-Tune; S=$B/build2/status.txt
cd /root/los21; bash $B/build/dbgfix.sh
export LC_ALL=C; J=${J:-16}
echo "$(date) BUILD START -j$J  free: $(df -h / | tail -1 | awk '{print $4}')" >> $S
source build/envsetup.sh >/dev/null 2>&1
breakfast gts210vewifi > /root/breakfast.log 2>&1 || { echo "BREAKFAST FAILED $(tail -5 /root/breakfast.log | tr '\n' ' ' | cut -c1-600)" >> $S; exit 1; }
m -j$J bacon > /root/build.log 2>&1 && echo "$(date) BUILD OK $(ls -la out/target/product/gts210vewifi/lineage-*.zip | tail -1)" >> $S || echo "$(date) BUILD FAILED: $(grep -E '^FAILED:|error:|ninja: build stopped' /root/build.log | grep -v thiserror | tail -6 | tr '\n' ' ' | cut -c1-900)" >> $S