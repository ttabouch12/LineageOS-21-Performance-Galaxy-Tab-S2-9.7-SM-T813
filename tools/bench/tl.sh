#!/system/bin/sh
# tl.sh: launch timeline for TikTok via real tap
p=com.zhiliaoapp.musically; am force-stop $p; input keyevent 224; input keyevent 3; sleep 2
input swipe 768 1600 768 300 300; sleep 2.5
logcat -c; log -t TTFF tap; input tap 866 1350; sleep 10
logcat -d -v time | grep -E "TTFF|START u0.*$p|Start proc.*$p|bindApplication|ActivityThread.*$p|Displayed $p|Choreographer.*Skipped|PumbaaPro started|Slow operation|art.*(GC|Explicit|Background)" | grep -v 'Slow operation.*broadcast' | head -30
