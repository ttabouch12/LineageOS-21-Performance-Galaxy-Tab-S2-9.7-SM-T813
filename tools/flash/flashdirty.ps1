# flashdirty.ps1: dirty-flash fresh ROM zip (keeps data) + b15 boot (new ramdisk) + Magisk, then mute. Fallback: TWRP backup old_los21_tuned.
$ErrorActionPreference='Continue'; $s=(adb get-serialno).Trim(); $P='C:\Users\Dell\Documents\T813-Tune'; $r="$P\rom"
$zip='lineage-21.0-20261129-UNOFFICIAL-gts210vewifi.zip'
function W($m){ "$(Get-Date -f HH:mm:ss) $m" | Tee-Object -Append "$P\rom\flashdirty.log" }
W 'copy rom'; wsl -d t813build -u root -- bash /mnt/c/Users/Dell/Documents/T813-Tune/build/copyrom.sh | Out-Null
W 'mk6'; Set-Location $P; docker run --rm -v t813src:/w -v "${P}:/out" t813k bash /out/scripts/mk6.sh 2>&1 | Select -Last 1 | % { W $_ }
W 'reboot recovery'; adb -s $s reboot recovery
$t=0; do { Start-Sleep 5; $t+=5; $st=(adb devices | Select-String $s) } until ($st -match 'recovery' -or $t -ge 120); W "state: $st"
if($st -notmatch 'recovery'){ W 'NO RECOVERY - abort'; exit 1 }
foreach($f in $zip,'boot_newrom_b15.img','Magisk.zip'){ adb -s $s push "$r\$f" /sdcard/ 2>&1 | Out-Null }
W 'install zip (dirty) + wipe dalvik'
adb -s $s shell "twrp wipe cache; twrp wipe dalvik; twrp install /sdcard/$zip" 2>&1 | Select-String 'succeeded|rror|fail' | % { W $_ }
W 'flash boot'; adb -s $s shell "dd if=/sdcard/boot_newrom_b15.img of=/dev/block/bootdevice/by-name/boot bs=4096 && sync" 2>&1 | % { W $_ }
adb -s $s shell "twrp install /sdcard/Magisk.zip" 2>&1 | Select-String 'Done|rror' | % { W $_ }
W 'reboot system'; adb -s $s reboot
$t=0; do { Start-Sleep 10; $t+=10; $b=(adb -s $s shell getprop sys.boot_completed 2>$null) } until ($b -match '1' -or $t -ge 600)
W "boot_completed=$b after ${t}s"
if($b -match '1'){ Start-Sleep 30; adb -s $s shell "su -c 'sh /data/local/tmp/mute.sh'" | % { W "mute: $_" } }
