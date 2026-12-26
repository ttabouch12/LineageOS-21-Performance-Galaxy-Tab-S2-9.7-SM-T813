# opt_b16.sh = opt_b14.sh + jump labels + less debug code. Same use as before: OPT=opt_b16.sh bash scripts/build6.sh
# JUMP=0 / NODBG=0 / TUNE=1 switch the parts on/off so they can be tested one at a time.
C="scripts/config --file $O/.config"
$C -d CC_OPTIMIZE_FOR_SIZE
$C -e CPU_BOOST
# tracepoints, perf, netfilter hooks, cfs bandwidth: patched NOPs instead of load+test+branch.
# Same 3.10 arm64 code; =y in msm8976 kernels jmpfbmx/android_kernel_qcom_msm8976, Escrima, Reviver, Trigon.
[ "${JUMP:-1}" = 1 ] && $C -e JUMP_LABEL
if [ "${NODBG:-1}" = 1 ]; then
  $C -d IOSCHED_TEST -d MMC_PERF_PROFILING -d DEBUG_NOTIFIERS -d SEC_VM_EVENT_STATE_TRACER -d ZSMALLOC_STAT
fi
# optional: instruction scheduling for A57/A53 (closest to A72/A53 that GCC 4.9 knows); no new instructions
[ "${TUNE:-0}" = 1 ] && export KCFLAGS="$KCFLAGS -mtune=cortex-a57.cortex-a53"
true