# Builds litetile.apk with plain SDK tools (no Gradle). Needs JDK 17+ and Android SDK build-tools + platform 34.
$bt="$env:LOCALAPPDATA\Android\Sdk\build-tools\36.0.0"; $jar="$env:LOCALAPPDATA\Android\Sdk\platforms\android-34\android.jar"
Set-Location $PSScriptRoot; Remove-Item out,classes -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory out,classes | Out-Null
& "$bt\aapt2.exe" link -o out\base.apk -I $jar --manifest AndroidManifest.xml --min-sdk-version 24 --target-sdk-version 34
javac -source 8 -target 8 -nowarn -Xlint:-options -cp $jar -d classes src\com\t813\litetile\LiteTile.java
& "$bt\d8.bat" --lib $jar --min-api 24 --output out (Get-ChildItem classes -Recurse -Filter *.class).FullName
Push-Location out; jar uf base.apk classes.dex; Pop-Location
& "$bt\zipalign.exe" -f 4 out\base.apk out\aligned.apk
if (-not (Test-Path debug.jks)) { keytool -genkeypair -keystore debug.jks -storepass android -keypass android -alias lite -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=litetile" }
& "$bt\apksigner.bat" sign --ks debug.jks --ks-pass pass:android --out out\litetile.apk out\aligned.apk