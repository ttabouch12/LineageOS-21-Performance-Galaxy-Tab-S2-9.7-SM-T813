cd /root/los21/device/samsung/msm8976-common/sepolicy; ls; F=file_contexts; ls -l $F
grep -q T813TUNE $F || cat >> $F <<'E'

# T813TUNE: these libs are loaded inside app processes; without the label only zygote children that preloaded them work
/(vendor|system/vendor)/lib(64)?/hw/gralloc\.msm8952\.so      u:object_r:same_process_hal_file:s0
/(vendor|system/vendor)/lib(64)?/hw/vulkan\.msm8952\.so       u:object_r:same_process_hal_file:s0
/(vendor|system/vendor)/lib(64)?/libmemalloc\.so              u:object_r:same_process_hal_file:s0
E
tail -6 $F
O=/root/los21/out/target/product/gts210vewifi/system/vendor/lib64
N=$(ls /root/los21/prebuilts/clang/host/linux-x86/clang-r*/bin/llvm-readelf | head -1)
for f in hw/gralloc.msm8952.so libmemalloc.so hw/vulkan.msm8952.so libqdMetaData.so; do echo "$f:"; $N -d $O/$f | grep NEEDED | grep -oE '\[.*\]' | tr '\n' ' '; echo; done