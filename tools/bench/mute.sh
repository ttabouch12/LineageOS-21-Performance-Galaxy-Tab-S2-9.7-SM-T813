#!/system/bin/sh
# mute.sh: silence everything (media, ring, notif, alarm, system) - user asleep
for st in 0 1 2 3 4 5 10; do cmd media_session volume --stream $st --set 0 >/dev/null 2>&1; done
cmd audio set-ringer-mode SILENT >/dev/null 2>&1 || settings put global mode_ringer 0
cmd media_session volume --stream 3 --get 2>/dev/null | tail -1
