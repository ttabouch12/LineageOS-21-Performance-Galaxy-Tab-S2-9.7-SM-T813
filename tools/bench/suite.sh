#!/system/bin/sh
# suite.sh <tag>: real-tap cold TTFF, hot start, comments, scroll -> /data/local/tmp/suite_<tag>.txt
O=/data/local/tmp/suite_$1.txt; T=/data/local/tmp
sh $T/mute.sh >/dev/null
{ echo "== $1 $(date)"
  sh $T/ttff.sh com.zhiliaoapp.musically 669 1352 3
  sh $T/ttff.sh app.morphe.android.youtube 866 1352 3 'MediaCodec.*ecoder'
  sh $T/ttff.sh com.android.chrome 473 722 3 NOMATCH
  for p in com.zhiliaoapp.musically app.morphe.android.youtube com.android.chrome; do sh $T/warm.sh $p; done
  sh $T/cmt.sh 5 2>/dev/null | grep -E '^cmt'
  echo "-- scroll"; sh $T/b6.sh 6 com.zhiliaoapp.musically | tail -1
  echo "== done"; } > $O 2>&1
