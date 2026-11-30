#!/bin/bash
# T813TUNE: our 3.10 kernel has a memfd_create backport (kernel/patches/10-memfd.sh); allow ART JIT + Perfetto to use it
cd /root/los21
sed -i 's/static constexpr int kRequiredMinor = 17;/static constexpr int kRequiredMinor = 10;  \/\/ T813TUNE: 3.10 + memfd backport/' art/libartbase/base/memfd.cc external/perfetto/src/tracing/ipc/memfd.cc
grep -n "kRequiredMinor = " art/libartbase/base/memfd.cc external/perfetto/src/tracing/ipc/memfd.cc
# T813TUNE: ART disables the *zygote* dual-view JIT on arm64 kernels < 3.12 (CacheOperationsMaySegFault),
# but our 3.10.108 already carries the fix (db6f41063 "arm64: don't treat cache maintenance faults as writes",
# ESR_EL1_CM in arch/arm64/mm/fault.c). Without this every 64-bit app runs "non JIT".
sed -i 's|return !IsKernelVersionAtLeast(3, 12);|return !IsKernelVersionAtLeast(3, 10);  // T813TUNE: kernel has db6f41063 (ESR_EL1_CM)|' /root/los21/art/libartbase/base/utils.cc
grep -n "T813TUNE" /root/los21/art/libartbase/base/utils.cc
