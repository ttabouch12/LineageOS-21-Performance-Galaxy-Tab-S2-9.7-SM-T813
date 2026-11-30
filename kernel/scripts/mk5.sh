#!/bin/bash
set -e; T=$(mktemp -d); cd $T
cp /out/kernel/los21/boot_magisk.img in.img; /w/magiskboot unpack -h in.img >/dev/null 2>&1
if [ "$RTBOFF" = 1 ]; then sed -i "s/msm_rtb.filter=0x237/msm_rtb.enable=0/" header; fi; grep "^cmdline" header
gzip -dc /out/kernel/Image.gz.${KB:-b5} > kernel
python3 - <<'PY'
import struct
k=bytearray(open('kernel','rb').read())
def find(v):
    b=struct.pack('<Q',v); r=[]; i=k.find(b)
    while i!=-1: r.append(i); i=k.find(b,i+1)
    return r
a=[o for o in find(1478400000) if struct.unpack_from('<Q',k,o-8)[0]==652800000]
b=[o for o in find(1574400000) if struct.unpack_from('<Q',k,o-8)[0]==652800000]
if not a and len(b)==1: print('A53 already 1574.4 in source at',hex(b[0])); raise SystemExit
assert len(a)==1, a
struct.pack_into('<Q',k,a[0],1574400000); open('kernel','wb').write(k); print('A53 PLL patched at',hex(a[0]))
PY
cp /out/kernel/oc/${DTV:-v2}/dt_src.img extra
/w/magiskboot repack in.img /out/kernel/los21/boot_${KB:-b5}_oc.img >/dev/null 2>&1; ls -l /out/kernel/los21/boot_${KB:-b5}_oc.img
