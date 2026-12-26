#!/bin/bash
# release boot image: v6 ramdisk from the ROM build + kernel b25 + device tree v9; put it into the ROM zip
set -e; O=/root/los21/out/target/product/gts210vewifi; Z=$(ls -t $O/lineage-21*.zip | head -1); MB=/w/magiskboot; T=$(mktemp -d); cd $T
unzip -q $Z boot.img; $MB unpack -h boot.img 2>&1 | tail -4; cat header; gzip -dc /out/kernel/Image.gz.b25 > kernel; cp /out/kernel/oc/v9/dt_src.img extra
sed -i 's/ zswap.enabled=0//g;s/msm_rtb.filter=0x237/msm_rtb.enable=0/;s/^cmdline=.*/& zswap.enabled=0/' header
$MB repack boot.img new.img >/dev/null 2>&1; ls -la boot.img new.img; [ $(stat -c %s new.img) -le 33554432 ]
mkdir c; cd c; $MB unpack -h ../new.img >/dev/null 2>&1; grep cmdline header; cmp kernel ../kernel; cmp ramdisk.cpio ../ramdisk.cpio; cmp extra ../extra && echo BOOT_REPACK_OK; mkdir r; cd r; cpio -idm < ../ramdisk.cpio 2>/dev/null; grep -rn 'biometrics/fp' . | head -3; cd ../..
mv new.img boot.img; N=/out/rom/lineage-21.0-v2.0-20261226-gts210vewifi.zip; cp $Z $N; zip -q $N boot.img; python3 -c "import zipfile;z=zipfile.ZipFile('$N');print('test',z.testzip());import hashlib;print(hashlib.sha256(z.read('boot.img')).hexdigest())"; sha256sum boot.img; cp boot.img /out/rom/boot_v2.0.img
unzip -p $N META-INF/com/google/android/updater-script | head -20
S=$O/system; ls -la $S/vendor/lib/soundfx/libt813spk.so $S/app/T813GfxDriver/*.apk; cmp $S/app/T813GfxDriver/T813GfxDriver.apk /out/build2/T813GfxDriver.apk && echo APK_SAME; grep gfx.driver $S/vendor/build.prop $S/build.prop; grep -c t813spk $S/vendor/etc/audio_effects.xml; head -1 $S/vendor/etc/ueventd.rc; unzip -p $S/product/media/bootanimation.zip desc.txt; ls $S/vendor/bin/hw | grep -E 'finger|gatek'; grep -E 'security_patch|ro.build.date=' $S/build.prop
cd /out/rom; sha256sum $(basename $N); rm -rf $T
