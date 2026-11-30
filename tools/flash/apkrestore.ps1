$s=(adb get-serialno).Trim(); $root='C:\Users\Dell\Documents\T813-Tune\backup'
adb -s $s shell "mkdir -p /data/local/tmp/apks" | Out-Null
adb -s $s push "$root\apks\." /data/local/tmp/apks/ 2>&1 | Out-Null
adb -s $s push "$root\inst.sh" /data/local/tmp/ 2>&1 | Out-Null
adb -s $s shell "sh /data/local/tmp/inst.sh"
