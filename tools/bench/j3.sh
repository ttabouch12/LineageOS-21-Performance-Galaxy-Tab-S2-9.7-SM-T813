#!/system/bin/sh
# j3.sh <pkg> [swipes]: launch + scroll + gfxinfo summary (fresh temp file each run)
p=$1; n=${2:-8}; T=/data/local/tmp/pfw; mkdir -p $T; f=$T/g.$$; rm -f $f
read W H <<EOT
$(dumpsys window displays | grep -oE 'cur=[0-9]+x[0-9]+' | head -1 | cut -d= -f2 | tr x ' ')
EOT
am force-stop $p; monkey -p $p -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 6
dumpsys gfxinfo $p reset >/dev/null
i=0; while [ $i -lt $n ]; do input swipe $((W/2)) $((H*3/4)) $((W/2)) $((H/4)) 250; sleep 1.2; input swipe $((W/2)) $((H/4)) $((W/2)) $((H*3/4)) 250; sleep 1.2; i=$((i+1)); done
dumpsys gfxinfo $p > $f 2>/dev/null
grep -m4 -E "Total frames|Janky frames:|^90th|^99th" $f | tr -s ' ' | tr '\n' '|'; echo; rm -f $f
