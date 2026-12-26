#!/bin/bash
# T813TUNE fix1: give the camera HAL Android 7's Fence. Run after apply_camera_los21.sh (which rebuilds the HAL copy). Idempotent.
set -euo pipefail
SRC=/root/los21; C=$SRC/device/samsung/msm8976-common; H=$SRC/vendor/samsung/msm8976-common/proprietary/t813tune/camera.msm8952.so
cp "$(dirname "$0")/Fence.cpp" $C/camera/Fence.cpp
python3 -I - $C/camera/Android.mk $H <<'PY'
import sys
p,h=sys.argv[1:3]; s=open(p).read()
if "libsync" not in s:
    a="LOCAL_MODULE := libshims_camera\n"; assert s.count(a)==1
    s=s.replace(a,"LOCAL_SHARED_LIBRARIES := libsync\n\n"+a); open(p,"w").write(s)
b=open(h,"rb").read()
for x in (b"C1Ei\0",b"D1Ev\0",b"4waitEi\0"):
    o=b"\0_ZN7android5Fence"+x; n=b"\0_ZN7android5F3nce"+x
    if b.count(n)>=1 and b.count(o)==0: continue
    print(x,"occurrences",b.count(o)); assert b.count(o)>=1
    b=b.replace(o,n)
open(h,"wb").write(b)
PY
readelf --dyn-syms -W $H | grep -E "5F[e3]nce"; readelf -dW $H | grep -c NEEDED; sha256sum $H