param([string]$img)
# safe kernel test: Android -> TWRP -> flash $img (verified) -> boot. If it lands in TWRP: grab logs, restore good kernel.
cd $HOME\Documents\T813-Tune
adb wait-for-device; $t0=Get-Date; while(((adb shell getprop sys.boot_completed 2>$null) -join '').Trim() -ne '1' -and ((Get-Date)-$t0).TotalSeconds -lt 120){ Start-Sleep 3 }
adb reboot recovery; Start-Sleep 10; adb wait-for-recovery; Start-Sleep 15; "$(Get-Date -f HH:mm:ss) in TWRP"
& .\scripts\flash_rec.ps1 $img
Start-Sleep 15; $t0=Get-Date; $seen=''
while(((Get-Date)-$t0).TotalSeconds -lt 240){ $st=((adb get-state 2>$null) -join '').Trim(); if($st -and $st -ne $seen){ "$([int]((Get-Date)-$t0).TotalSeconds)s state=$st"; $seen=$st }
  if($st -eq 'device' -and ((adb shell getprop sys.boot_completed 2>$null) -join '').Trim() -eq '1'){ "BOOT_COMPLETED after $([int]((Get-Date)-$t0).TotalSeconds)s"; break }; if($st -eq 'recovery'){ break }; Start-Sleep 3 }
if($seen -eq 'device'){ Start-Sleep 25; adb push bench\kt.sh /data/local/tmp/kt.sh | Out-Null; adb shell su -c "sh /data/local/tmp/kt.sh" 2>&1; return }
"NOT BOOTED (state=$seen). If no adb: tablet is in Download mode -> Power+VolDown, then Power+Home+VolUp"
$t0=Get-Date; while(((Get-Date)-$t0).TotalMinutes -lt 25){ if(((adb get-state 2>$null) -join '').Trim() -eq 'recovery'){ Start-Sleep 12
  adb shell "cat /proc/last_kmsg 2>/dev/null" > logs\last_fail_kmsg.txt; & .\scripts\flash_rec.ps1 kernel\los21\boot_los21_oc.img; "RESTORED good kernel"; return }; Start-Sleep 4 }
