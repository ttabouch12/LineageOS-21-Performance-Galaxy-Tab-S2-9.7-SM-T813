#!/system/bin/sh
# lowres.sh on|off : render at 1536x1152 (-44% pixels, same UI size). Comments sheet: 7% jank vs 15-42% native.
case "$1" in on) wm size 1152x1536; wm density 240;; *) wm size reset; wm density reset;; esac; wm size; wm density
