#!/system/bin/sh
MODDIR=${0%/*}
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 2; done
# v13: thermal-engine with our config (same 90C trips, release at 80C instead of 55C; ported from v12e)
nohup sh $MODDIR/thermald.sh >/dev/null 2>&1 &
sleep 30
sh $MODDIR/tune.sh > $MODDIR/last_run.log 2>&1
# --- D: background limits + F: UI ---
device_config put activity_manager max_cached_processes 8
for p in com.zhiliaoapp.musically com.ss.android.ugc.trill; do cmd appops set $p RUN_ANY_IN_BACKGROUND ignore 2>/dev/null; done
settings put global disable_window_blurs 1
settings put global window_animation_scale 0.5; settings put global transition_animation_scale 0.5; settings put global animator_duration_scale 0.5
# re-apply clocks/GPU after thermal-engine settles
sleep 60; sh $MODDIR/tune.sh >> $MODDIR/last_run.log 2>&1
# launch/touch boost daemon
nohup sh $MODDIR/boostd.sh >/dev/null 2>&1 &
# weekly-ish TRIM for F2FS (once per boot, delayed)
(sleep 600; sm fstrim 2>/dev/null) &
# v7: AOT compiler daemon (fast installs; compile later when screen off or charging; nightly full pass)
nohup sh $MODDIR/aotd.sh >/dev/null 2>&1 &
# v10: TikTok security SDK streams gyro/accel/rotation nonstop (SensorService ~10% CPU) -> idle its sensors
cmd sensorservice set-uid-state com.zhiliaoapp.musically idle 2>/dev/null
# v10: free RAM when TikTok/YouTube/Chrome comes to front
nohup sh $MODDIR/memd.sh >/dev/null 2>&1 &
# v10w: dynamic TCP delayed-ACK for Wi-Fi throughput
nohup sh $MODDIR/netd.sh >/dev/null 2>&1 &
# v10s: KTweak subset (only nodes present on 3.10): faster fork, less perf/vmstat overhead
echo 1 > /proc/sys/kernel/sched_child_runs_first
echo 5 > /proc/sys/kernel/perf_cpu_time_max_percent
echo 10 > /proc/sys/vm/stat_interval
echo 3000 > /proc/sys/vm/dirty_writeback_centisecs
# v10s: Lite display tile + automatic stream mode (Artemis/Moonlight)
nohup sh $MODDIR/streamd.sh >/dev/null 2>&1 &
