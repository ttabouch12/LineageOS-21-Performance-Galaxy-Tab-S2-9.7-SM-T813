# Samsung release made read_ahead_kb read-only (S_IRUGO). Android 14 apexd must write it for loop devices,
# else apexd-bootstrap fails -> init reboots to bootloader (= Samsung Download mode). retiredtab ROM has 0644.
sed -i 's/\.attr = {\.name = "read_ahead_kb", \.mode = S_IRUGO }/.attr = {.name = "read_ahead_kb", .mode = S_IRUGO | S_IWUSR }/' block/blk-sysfs.c
grep -q '"read_ahead_kb", .mode = S_IRUGO | S_IWUSR' block/blk-sysfs.c && echo "read_ahead_kb patch applied" || { echo "read_ahead_kb PATCH FAILED"; exit 1; }
