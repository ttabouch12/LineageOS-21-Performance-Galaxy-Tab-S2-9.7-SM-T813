#!/bin/bash
O=/root/los21/out/target/product/gts210vewifi; D=/mnt/c/Users/Dell/Documents/T813-Tune/rom
rm -f /root/lineage.sha256
mkdir -p $D; cp $O/lineage-21.0-20261129-UNOFFICIAL-gts210vewifi.zip $O/boot.img $O/recovery.img $D/
cd $D; sha256sum lineage-21*.zip > lineage.sha256; ls -la
