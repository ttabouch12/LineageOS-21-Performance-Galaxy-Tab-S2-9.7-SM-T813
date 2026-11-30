#!/bin/bash
# New-ROM boot: b15 kernel + OC dt (from boot_b15_oc.img) + NEW LOS21 ramdisk (unrooted; Magisk added in TWRP)
set -e; T=$(mktemp -d); cd $T
mkdir old new
(cd old && /w/magiskboot unpack -h /out/kernel/los21/boot_b15_oc.img >/dev/null 2>&1)
(cd new && /w/magiskboot unpack -h /out/rom/boot.img >/dev/null 2>&1)
ls old new
cp new/ramdisk.cpio old/ramdisk.cpio
grep '^cmdline' old/header new/header
cd old; /w/magiskboot repack /out/kernel/los21/boot_b15_oc.img /out/rom/boot_newrom_b15.img >/dev/null 2>&1
ls -l /out/rom/boot_newrom_b15.img
