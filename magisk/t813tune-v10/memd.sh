#!/system/bin/sh
# v10 memory daemon:
# 1) heavy app (TikTok/YouTube/Chrome activity) resumes -> am kill-all (cached/background only), 90s ratelimit
# 2) TikTok in background > BGMAX s -> am kill (no kernel freezer on 3.10: bg TikTok burns 15-23% of a core)
MODDIR=${0%/*}; LOG=$MODDIR/memd.log; ST=/dev/memd_tt; BGMAX=180
HEAVY="com.ss.android.ugc.aweme com.google.android.apps.youtube org.chromium.chrome com.google.android.apps.chrome"
mem(){ awk '/^MemFree|^Cached/{s+=$2} END{print s}' /proc/meminfo; }
log(){ [ $(wc -c < $LOG 2>/dev/null || echo 0) -gt 50000 ] && tail -c 10000 $LOG > $LOG.t && mv $LOG.t $LOG; echo "$(date '+%m-%d %H:%M:%S') $*" >> $LOG; }
echo fg > $ST
# lmkd legacy minfree: kill cached apps earlier (keeps page cache for TikTok code; scroll majfaults -65%)
LMK="18432:0,23040:100,27648:200,32256:250,102400:900,128000:950"
lmkset(){ [ "$(getprop sys.lmk.minfree_levels)" = "$LMK" ] || { setprop sys.lmk.minfree_levels $LMK; setprop lmkd.reinit 1; }; }
lmkset
( while :; do sleep 30; lmkset; s=$(cat $ST 2>/dev/null); case $s in bg:*)
    read up _ < /proc/uptime; t=${s#bg:}; if [ $(( ${up%.*} - t )) -ge $BGMAX ] && pidof com.zhiliaoapp.musically >/dev/null; then
      am kill com.zhiliaoapp.musically; echo idle > $ST; log "tiktok bg>${BGMAX}s killed"; fi;; esac; done ) &
last=0
logcat -b events -T 1 -s wm_on_resume_called:I 2>/dev/null | while read l; do
  case "$l" in *com.ss.android.ugc.aweme*) echo fg > $ST;; *) [ "$(cat $ST)" = fg ] && { read up _ < /proc/uptime; echo "bg:${up%.*}" > $ST; };; esac
  hit=0; for p in $HEAVY; do case "$l" in *"$p"*) hit=1;; esac; done
  [ $hit = 1 ] || continue
  read up _ < /proc/uptime; now=${up%.*}; [ $((now - last)) -lt 90 ] && continue; last=$now
  f0=$(mem); am kill-all; sleep 2; log "kill-all avail ${f0}->$(mem)kB"
done
