#!/system/bin/sh
# on-device: install every /data/local/tmp/apks/<pkg>/ (split-aware) via pm sessions
cd /data/local/tmp/apks
for p in com.topjohnwu.magisk com.google.android.gms com.android.vending app.revanced.android.gms $(ls); do
  [ -d "$p" ] || continue; [ -f "$p/.done" ] && continue
  id=$(pm install-create -r -d | sed 's/.*\[\([0-9]*\)\].*/\1/')
  for f in $p/*.apk; do pm install-write -S $(stat -c %s $f) $id $(basename $f) $f >/dev/null; done
  r=$(pm install-commit $id); echo "$p: $r"; case "$r" in Success*) touch $p/.done;; esac
done
