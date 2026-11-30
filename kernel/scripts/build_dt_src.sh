#!/bin/bash
# in docker: build_dt_src.sh <override.dtsi> <out_dt.img> <cmpdir>
set -e; OV=/out/$1; OUT=/out/$2; CMP=/out/$3
cd /w/src; D=arch/arm/boot/dts/samsung/msm8976
git checkout -- $D 2>/dev/null || true
for r in r01 r02 r04; do cp $OV $D/zz-oc.dtsi; echo '#include "zz-oc.dtsi"' >> $D/msm8976-sec-gts210vewifi-eur-$r.dts; done
export ARCH=arm64 CROSS_COMPILE=/w/gcc49/bin/aarch64-linux-android-
make O=${DTO:-/w/out3} dtbs 2>&1 | grep -iE "error|warning: .*zz-oc" | head || true
git checkout -- $D; rm -f $D/zz-oc.dtsi
B=${DTO:-/w/out3}/arch/arm64/boot/dts; T=$(mktemp -d); cp $B/msm8976-sec-gts210vewifi-eur-r0{1,2,4}.dtb $T/
/w/src/tools/dtbTool -o $OUT -s 2048 -p ${DTO:-/w/out3}/scripts/dtc/ $T/ >/dev/null && ls -l $OUT
i=0; for r in r01 r02 r04; do n=$(printf %02d $i); ${DTO:-/w/out3}/scripts/dtc/dtc -q -s -I dtb -O dts -o $T/$n.dts $T/msm8976-sec-gts210vewifi-eur-$r.dtb
  echo "diff $r vs $CMP/$n.dts: $(diff <(grep -v phandle $T/$n.dts) <(grep -v phandle $CMP/$n.dts) | grep -c '^[<>]') lines"; i=$((i+1)); done
mkdir -p $CMP/src_dts; cp $T/*.dts $CMP/src_dts/; cd /w/src && echo "git clean: $(git status --short arch | wc -l)"
