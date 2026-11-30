# APK-only backup of user apps (incl. split APKs) from the T813 over USB
$s=(adb get-serialno).Trim(); $root='C:\Users\Dell\Documents\T813-Tune\backup\apks'
New-Item -ItemType Directory -Force $root | Out-Null
$pkgs = adb -s $s shell pm list packages -3 | % { $_ -replace '^package:','' } | ? { $_ }
$ok=0; $fail=@()
foreach($p in $pkgs){
  $dir = Join-Path $root $p; New-Item -ItemType Directory -Force $dir | Out-Null
  $paths = adb -s $s shell pm path $p | % { $_ -replace '^package:','' } | ? { $_ }
  $good=$true
  foreach($ap in $paths){ adb -s $s pull $ap $dir 2>&1 | Out-Null; if(-not (Test-Path (Join-Path $dir (Split-Path $ap -Leaf)))){ $good=$false } }
  if($good -and $paths){ $ok++ } else { $fail += $p }
}
$pkgs | Set-Content (Join-Path $root 'packages.txt')
"apps=$($pkgs.Count) ok=$ok failed=$($fail -join ',')"
"size MB: " + [math]::Round(((Get-ChildItem $root -Recurse -File | Measure-Object Length -Sum).Sum/1MB),0)
