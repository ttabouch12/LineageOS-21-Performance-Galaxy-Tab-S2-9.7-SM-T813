#!/bin/bash
# T813TUNE: port the camera (HAL3 via binderized provider@2.4) to the LineageOS 21 tree. Idempotent.
set -euo pipefail
SRC=/root/los21; C=$SRC/device/samsung/msm8976-common; V=$SRC/vendor/samsung/msm8976-common
PATCHELF=$SRC/prebuilts/extract-tools/linux-x86/bin/patchelf-0_18
python3 -I - "$C" "$V" "$PATCHELF" <<'PY'
import sys,hashlib,subprocess,os,shutil
C,V,PE=sys.argv[1:4]
def edit(p,old,new):
    s=open(p).read()
    if new in s: print("already",p); return
    assert s.count(old)==1,(p,s.count(old),old)
    open(p,"w").write(s.replace(old,new)); print("edited",p)
# --- blobs (patched copies; originals stay untouched) ---
T=V+"/proprietary/t813tune"; os.makedirs(T,exist_ok=True)
def sha(p): return hashlib.sha256(open(p,"rb").read()).hexdigest()
hal=V+"/proprietary/lib/hw/camera.vendor.msm8952.so"; q=V+"/proprietary/lib/libqomx_core.so"
assert sha(hal)=="bbc503372ce5d172336b913caab46e0b1d90cb2ef777555efb269ba73f5894ec"
assert sha(q)=="390a3b326b107d6fd30b44662e3ac6c5ee3f32f8a99c1ffc01e71943c792f0bb"
h=T+"/camera.msm8952.so"; shutil.copyfile(hal,h)
subprocess.run([PE,"--add-needed","libshims_camera.so",h],check=True)
b=bytearray(open(h,"rb").read())
sig=bytes.fromhex("2de9f04f9fb0384d0df10808814640467d442d688a4603ac")
assert b.count(sig)==1; off=b.find(sig); print("display.qservice helper at",hex(off)); assert off==0x3aea0
b[off:off+4]=bytes.fromhex("00207047"); open(h,"wb").write(b)   # movs r0,#0; bx lr
b=bytearray(open(q,"rb").read())
for o,x in {0xffc:"fff74aec",0x130a:"fff7c4ea"}.items():         # blx dlclose@plt
    assert b[o:o+4]==bytes.fromhex(x); b[o:o+4]=bytes.fromhex("002000bf")  # movs r0,#0; nop
open(T+"/libqomx_core.so","wb").write(b)
P="    vendor/samsung/msm8976-common/proprietary/"
edit(V+"/msm8976-common-vendor.mk",P+"lib/libqomx_core.so:system/lib/libqomx_core.so \\\n",
 P+"t813tune/libqomx_core.so:system/lib/libqomx_core.so \\\n"+P+"t813tune/camera.msm8952.so:system/vendor/lib/hw/camera.msm8952.so \\\n")
# --- product ---
edit(C+"/msm8976.mk","""# Camera
#PRODUCT_PACKAGES += \\
#    android.hardware.camera.provider@2.4-impl \\
#    camera.device@1.0-impl \\
#    camera.msm8952 \\
#    libshims_camera

PRODUCT_NO_CAMERA := true
""","""# Camera
# T813TUNE: HAL3 through the 32-bit binderized provider. vendor/lib/hw/camera.msm8952.so is Samsung's HAL itself
# (patched copy, see vendor/samsung/msm8976-common), not the old HAL1 wrapper. PRODUCT_NO_CAMERA removed -> Aperture
PRODUCT_PACKAGES += \\
    android.hardware.camera.provider@2.4-impl:32 \\
    android.hardware.camera.provider@2.4-service \\
    libshims_camera
""")
edit(C+"/system.prop","# Camera\nmedia.camera.ts.monotonic=1\n","# Camera\nmedia.camera.ts.monotonic=1\n# T813TUNE: Android 14 has no HAL1 support\npersist.camera.HAL3.enabled=1\n")
edit(C+"/manifest.xml",'<name>android.hardware.camera.provider</name>\n        <transport arch="32+64">passthrough</transport>','<name>android.hardware.camera.provider</name>\n        <!-- T813TUNE: was passthrough -->\n        <transport>hwbinder</transport>')
# --- sepolicy ---
edit(C+"/sepolicy/cameraserver.te","allow cameraserver vendor_file:file r_file_perms;\n","# T813TUNE: loads the gralloc mapper in-process\nallow cameraserver vendor_file:file { r_file_perms execute };\n")
p=C+"/sepolicy/file_contexts"; s=open(p).read()
if "libbinder\\.so" not in s:
    open(p,"a").write("""# T813TUNE: same for cameraserver (camera buffers are mapped through gralloc)
/(vendor|system/vendor)/lib(64)?/libbinder\\.so                u:object_r:same_process_hal_file:s0
/(vendor|system/vendor)/lib(64)?/libui\\.so                    u:object_r:same_process_hal_file:s0
""")
# --- makefile: only the shim (the HAL1 wrapper stays in Android.mk.old) ---
open(C+"/camera/Android.mk","w").write("""# T813TUNE: symbols Samsung's camera HAL needs and Android 14 no longer has.
# The HAL1 wrapper (CameraWrapper.cpp) is not built: see Android.mk.old
LOCAL_PATH := $(call my-dir)

include $(CLEAR_VARS)

LOCAL_SRC_FILES := \\
    CameraParameters.cpp \\
    Fence.cpp

LOCAL_MODULE := libshims_camera
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_TAGS := optional

LOCAL_32_BIT_ONLY := true
include $(BUILD_SHARED_LIBRARY)
""")
# --- recording profiles: rear sensor is 3264x2448, so the 3840x2160 entries can never open ---
import re
p=C+"/configs/media_profiles_V1_0.xml"; s=open(p).read()
if "T813TUNE" not in s:
    s,n=re.subn(r'    <EncoderProfile quality="timelapse2160p".*?</EncoderProfile>\n\n?','',s,flags=re.S)
    s,m=re.subn(r'(quality="(?:timelapse)?high" fileFormat="mp4" duration="30">\n      <Video codec="h264"\n\s*bitRate=")42000000("\n\s*width=")3840("\n\s*height=")2160"',r'\g<1>20000000\g<2>1920\g<3>1080"',s)
    assert n==3 and m==3 and "3840" not in s.split("<VideoEncoderCap")[0],(n,m)
    s=s.replace('    <CamcorderProfiles cameraId="0">','    <!-- T813TUNE: "high" is 1080p, 2160p entries removed (sensor is 3264x2448) -->\n    <CamcorderProfiles cameraId="0">',1)
    open(p,"w").write(s); print("edited",p)
PY
T=$V/proprietary/t813tune; sha256sum $T/*; readelf -dW $T/camera.msm8952.so | grep -E "NEEDED|SONAME"; readelf -lW $T/camera.msm8952.so | sed -n 1,25p; xxd -s 0x3aea0 -l 8 $T/camera.msm8952.so