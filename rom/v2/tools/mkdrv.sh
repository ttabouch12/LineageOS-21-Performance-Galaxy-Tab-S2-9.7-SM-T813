# Driver APK for the official Android updatable driver path: V@269 only for opted-in apps
W=/tmp/drvapk; rm -rf $W; mkdir -p $W/lib/arm64-v8a $W/lib/armeabi-v7a $W/assets; cd $W
S=/tmp/v269/drv   # V@269 libraries go here: lib/ and lib64/, each with egl/libEGL_adreno.so, egl/libGLESv1_CM_adreno.so, egl/libGLESv2_adreno.so, libadreno_utils.so, libgsl.so, libllvm-glnext.so
# libEGL_adreno opens its GLES library by a hard-coded path (the system's driver, wrong version). Make it a plain name.
python3 - <<'PY'
for d in ('lib','lib64'):
    p='/tmp/v269/drv/%s/egl/libEGL_adreno.so'%d; b=open(p,'rb').read(); o=('/vendor/%s/egl/libGLESv2_adreno.so'%d).encode(); n=b'libGLESv2_adreno.so'
    open(p,'wb').write(b.replace(o+b'\0',n+b'\0'*(len(o)-len(n)+1)))
PY
for a in "lib64 arm64-v8a" "lib armeabi-v7a"; do set -- $a
 for l in egl/libEGL_adreno egl/libGLESv1_CM_adreno egl/libGLESv2_adreno libadreno_utils libgsl libllvm-glnext; do cp $S/$1/$l.so lib/$2/; done; done
printf 'libhardware.so\nlibcutils.so\n' > assets/sphal_libraries.txt
cat > AndroidManifest.xml <<'X'
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="tn.t813.gfxdriver" android:versionCode="271" android:versionName="269">
 <uses-sdk android:minSdkVersion="29" android:targetSdkVersion="34"/>
 <application android:label="T813 GPU driver V269" android:hasCode="false" android:forceQueryable="true" android:extractNativeLibs="false" android:multiArch="true"><meta-data android:name="com.android.graphics.driver.build_time" android:value="L1600000000"/></application>
</manifest>
X
H=/root/los21/out/host/linux-x86; J=$(ls /root/los21/prebuilts/sdk/34/public/android.jar /root/los21/prebuilts/sdk/current/public/android.jar 2>/dev/null | head -1)
$H/bin/aapt2 link -o u.apk --manifest AndroidManifest.xml -I $J -A assets || exit 1
zip -q -0 -r u.apk lib && $H/bin/zipalign -p -f 4 u.apk a.apk
JV=$(ls -d /root/los21/prebuilts/jdk/jdk17/linux-x86/bin); K=/root/los21/build/make/target/product/security/testkey
$JV/java -jar $H/framework/apksigner.jar sign --key $K.pk8 --cert $K.x509.pem --out /out/build2/T813GfxDriver.apk a.apk && ls -la /out/build2/T813GfxDriver.apk
tail -c 300 /root/fp.log; ls -la /out/rom/*b22* /out/*b22* /out/kernel/*b22* /out/scripts/*b22*.img 2>/dev/null; tail -20 /root/b22.log | head -19; grep -h 'module_param\|echo.*sys/module' /out/build2/wifi/1[4-7]*.sh /out/build2/wifi/20*.sh | cut -c1-140