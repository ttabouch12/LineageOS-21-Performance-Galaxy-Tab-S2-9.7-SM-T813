#!/bin/bash
# retiredtab recipe step 4-6: manifest diff -> sync -> patches -> opts -> build
export PATH=/root/bin:$PATH; cd /root/los21; S=/mnt/c/Users/Dell/Documents/T813-Tune/build/build_status.txt
echo "recipe start $(date)" > $S
(cd .repo/manifests && git stash -q --include-untracked 2>/dev/null; patch -p1 -N -s < /root/bm/21/UL-patches-2024/mar-mani-2025.diff && echo "manifest diff OK" || echo "manifest diff FAIL") >> $S
repo sync -c -j8 --force-sync --no-clone-bundle --no-tags >> /root/sync2.log 2>&1 && echo "resync OK $(date)" >> $S || { echo "resync FAIL $(grep -iE 'error' /root/sync2.log | tail -3 | tr '\n' ' ' | cut -c1-400)" >> $S; exit 1; }
bash /mnt/c/Users/Dell/Documents/T813-Tune/build/patch.sh >/dev/null; sed 's/^/  /' /mnt/c/Users/Dell/Documents/T813-Tune/build/patch_status.txt >> $S
bash /mnt/c/Users/Dell/Documents/T813-Tune/build/opt.sh >/dev/null
exec bash /mnt/c/Users/Dell/Documents/T813-Tune/build/build.sh
