#!/system/bin/sh
# v12e thermald (ported to v13-legacy): run Qualcomm thermal-engine with our config (same 90C trips, release at 80C instead of 55C).
# Stock built-in config clears at 55C -> big cores stuck at 1.19 GHz for minutes after any heavy burst.
# Safety: if our instance can't run, the stock service is restarted.
MODDIR=${0%/*}; C=$MODDIR/te.conf; B=/vendor/bin/thermal-engine
[ -s $C ] || exit 0
setprop ctl.stop thermal-engine; sleep 1
n=0; while [ $n -lt 5 ]; do $B -c $C >/dev/null 2>&1; n=$((n+1)); sleep 2; done
setprop ctl.start thermal-engine   # our copy kept dying -> fall back to stock
