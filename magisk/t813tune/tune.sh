#!/system/bin/sh
# T813 Tune v3 (applied 30s after boot). Revert: remove module in Magisk + reboot.
w(){ [ -e "$1" ] || { echo "skip $1"; return; }; echo "$2" > "$1" 2>/dev/null && echo "ok $1=$2" || echo "FAIL $1 ($2)"; }
C=/sys/devices/system/cpu
# --- RAM: zram 2G lz4 ---
swapoff /dev/block/zram0 2>/dev/null
w /sys/block/zram0/reset 1
grep -q lz4 /sys/block/zram0/comp_algorithm && w /sys/block/zram0/comp_algorithm lz4
w /sys/block/zram0/max_comp_streams 4
w /sys/block/zram0/disksize 2147483648
mkswap /dev/block/zram0 >/dev/null && swapon /dev/block/zram0 && echo "zram on" || echo "FAIL zram"
w /proc/sys/vm/swappiness 100
w /proc/sys/vm/page-cluster 0
w /proc/sys/vm/vfs_cache_pressure 80
w /proc/sys/vm/dirty_ratio 30
w /proc/sys/vm/dirty_background_ratio 10
w /sys/module/lowmemorykiller/parameters/minfree "18432,23040,27648,32256,40960,51200"
# --- A: foreground work on big cores ---
w $C/cpu4/core_ctl/min_cpus 4
w /proc/sys/kernel/sched_downmigrate 60
w /proc/sys/kernel/sched_upmigrate 80
w /proc/sys/kernel/sched_boost 1
w /dev/cpuset/background/cpus 0-1
w /dev/cpuset/system-background/cpus 0-3
# --- B: fast CPU ramp + min clocks ---
L=$C/cpu0/cpufreq; B=$C/cpu4/cpufreq
w $L/scaling_min_freq 1017600
w $B/scaling_min_freq 1190400
w $L/interactive/hispeed_freq 1305600
w $L/interactive/go_hispeed_load 60
w $L/interactive/above_hispeed_delay 20000
w $L/interactive/timer_rate 10000
w $L/interactive/io_is_busy 1
w $B/interactive/hispeed_freq 1612800
w $B/interactive/go_hispeed_load 60
w $B/interactive/above_hispeed_delay 20000
w $B/interactive/target_loads "65 1612800:75"
w $B/interactive/timer_rate 10000
w $B/interactive/min_sample_time 40000
w $B/interactive/io_is_busy 1
# --- C: GPU floor 432 MHz, slower nap ---
K=/sys/class/kgsl/kgsl-3d0
w $K/max_pwrlevel 0
w $K/min_pwrlevel $(i=0; for f in $(cat $K/gpu_available_frequencies); do [ $f -le 432000000 ] && { echo $i; break; }; i=$((i+1)); done)
w $K/idle_timer 250
# --- I/O ---
for q in /sys/block/mmcblk0/queue /sys/block/mmcblk1/queue; do
  [ -d $q ] || continue
  case "$(cat $q/scheduler)" in *deadline*) w $q/scheduler deadline;; esac
  w $q/nr_requests 256; w $q/add_random 0; w $q/iostats 0; w $q/rq_affinity 2
done
# --- W2: TCP / network ---
w /proc/sys/net/ipv4/tcp_congestion_control westwood
w /proc/sys/net/core/rmem_max 16777216
w /proc/sys/net/core/wmem_max 16777216
w /proc/sys/net/ipv4/tcp_rmem "4096 262144 16777216"
w /proc/sys/net/ipv4/tcp_wmem "4096 262144 16777216"
w /proc/sys/net/core/netdev_max_backlog 5000
w /proc/sys/net/ipv4/tcp_slow_start_after_idle 0
w /proc/sys/net/ipv4/tcp_fastopen 3
# Wi-Fi (SDIO mmc2) interrupt -> big core 5
for n in $(grep -E "mmc2$" /proc/interrupts | cut -d: -f1 | tr -d ' '); do w /proc/irq/$n/smp_affinity_list 5; done
# v9: in-kernel input boost (CONFIG_CPU_BOOST) replaces the shell touch boost
P=/sys/module/cpu_boost/parameters
if [ -d $P ]; then
  w $P/input_boost_freq "0:1401600 1:1401600 2:1401600 3:1401600 4:1804800 5:1804800 6:1804800 7:1804800"  # v12: harder touch boost
  w $P/input_boost_ms 1200
  [ -e $P/sched_boost_on_input ] && w $P/sched_boost_on_input 1
fi
P=/sys/module/governor_msm_adreno_tz/parameters; [ -d $P ] && w $P/adreno_idler_active 1
