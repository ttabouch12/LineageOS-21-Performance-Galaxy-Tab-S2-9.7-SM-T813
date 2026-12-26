#!/system/bin/sh
# v10w: dynamic TCP delayed-ACK for Wi-Fi (SDIO chip loses ~40% to per-packet ACKs).
# Heavy download (>800 rx pkts/s) -> ACK every 16 segs (46->74 Mbps). Light/idle -> stock (1) so page loads stay snappy.
P=/proc/sys/net/ipv4; R=/sys/class/net/wlan0/statistics/rx_packets; S=/dev/t813_screen
SEG=16; ON=800; OFF=300
set_mode(){ [ "$1" = "$m" ] && return; m=$1
  if [ $1 = hi ]; then echo $SEG > $P/tcp_delack_seg; echo 1 > $P/tcp_use_userconfig
  else echo 0 > $P/tcp_use_userconfig; echo 1 > $P/tcp_delack_seg; fi; }
m=x; set_mode lo; low=0; prev=0; read prev < $R 2>/dev/null
while :; do
  sc=on; read sc < $S 2>/dev/null; [ "$sc" = off ] && t=3 || t=1
  sleep $t; cur=0; read cur < $R 2>/dev/null; r=$(( (cur-prev)/t )); prev=$cur
  [ $r -lt 0 ] && r=0
  if [ $r -ge $ON ]; then low=0; set_mode hi
  elif [ $r -lt $OFF ]; then low=$((low+1)); [ $low -ge 3 ] && set_mode lo; fi
done