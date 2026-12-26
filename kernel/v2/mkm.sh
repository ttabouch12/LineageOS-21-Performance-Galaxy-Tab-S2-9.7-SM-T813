#!/bin/bash
# mkm.sh <kb> [dtimg]: new kernel into the RUNNING Magisk boot image (keeps ramdisk+root)
set -e; KB=$1; T=$(mktemp -d); cd $T; MB=/w/magiskboot
cp ${BASE:-/out/rom/boot_v3_b21_magisk.img} in.img; $MB unpack -h in.img >/dev/null 2>&1; cp kernel k_old
gzip -dc /out/kernel/Image.gz.$KB > kernel; echo "kernel $(stat -c %s k_old) -> $(stat -c %s kernel)"; strings kernel | grep -m1 'Linux version' | cut -c1-90
$MB hexpatch kernel 736B69705F696E697472616D667300 77616E745F696E697472616D667300 2>&1 | tail -1
[ -n "$2" ] && cp /out/$2 extra
grep -a -c 'uv_apc1' kernel || true
$MB repack in.img /out/rom/boot_$KB.img >/dev/null 2>&1; ls -l /out/rom/boot_$KB.img
mkdir c; cd c; $MB unpack ../../$(basename $T)/in.img >/dev/null 2>&1; rm -f *; $MB unpack /out/rom/boot_$KB.img >/dev/null 2>&1; cmp kernel ../kernel && cmp ramdisk.cpio ../ramdisk.cpio && echo REPACK_OK; rm -rf $T