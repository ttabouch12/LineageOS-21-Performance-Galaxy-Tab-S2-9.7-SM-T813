#!/bin/bash
# compare files.list with owner/mode/label inside the freshly built system.img
O=/root/los21/out/target/product/gts210vewifi; H=/root/los21/out/host/linux-x86/bin; B=/path/to/T813-Tune/build2/camera/bundle
I=$O/system.img; R=/root/cam_work/sys.raw
if file $I | grep -qi sparse; then (which simg2img || ls $H/simg2img) ; $H/simg2img $I $R; else ln -sf $I $R; fi
n=0; bad=0
while read -r f m o l; do case "$f" in \#*) continue;; esac
 x=$(debugfs -R "stat /$f" $R 2>/dev/null); g=$(debugfs -R "ea_get /$f security.selinux" $R 2>/dev/null | grep -o 'u:object_r:[a-z0-9_]*:s0')
 mode=$(echo "$x" | grep -o 'Mode: *[0-7]*' | grep -o '[0-7]*$' | sed 's/^0//'); own=$(echo "$x" | sed -n 's/.*User: *\([0-9]*\) *Group: *\([0-9]*\).*/\1:\2/p')
 n=$((n+1)); [ "$l" = "$g" ] && [ "${m#d}" = "$mode" ] && [ "$o" = "$own" ] || { bad=$((bad+1)); echo "DIFF $f list=[$m $o $l] img=[$mode $own $g]"; }
done < $B/files.list
echo "checked $n, differences $bad"
for l in lib lib64; do for f in libbinder libui libmemalloc hw/gralloc.msm8952; do echo "$l/$f $(debugfs -R "ea_get /system/vendor/$l/$f.so security.selinux" $R 2>/dev/null)"; done; done
debugfs -R "ls -p /system/vendor/lib64/hw" $R 2>/dev/null | grep -c camera