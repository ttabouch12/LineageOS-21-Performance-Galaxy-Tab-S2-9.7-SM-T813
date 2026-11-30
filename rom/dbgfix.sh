#!/bin/bash
# OTA packaging runs `zip -r` (follows symlinks) over target_files; ROOT/d -> /sys/kernel/debug
# resolves on the build host and, as root, zip blocks forever on trace_pipe_raw. Hide debugfs/tracefs.
for m in /sys/kernel/debug/tracing /sys/kernel/tracing /sys/kernel/debug; do mountpoint -q $m && umount -l $m; done
mountpoint -q /sys/kernel/debug && echo "debugfs still mounted" || echo "debugfs hidden"
