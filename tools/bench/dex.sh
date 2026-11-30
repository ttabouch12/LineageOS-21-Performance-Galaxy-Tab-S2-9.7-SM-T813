#!/system/bin/sh
dumpsys package dexopt > /data/local/tmp/dex.txt
for p in com.zhiliaoapp.musically app.morphe.android.youtube com.android.chrome; do
  echo "$p: $(grep -A4 "\[$p\]" /data/local/tmp/dex.txt | grep -m1 arm64 | tr -s ' ')"; done
