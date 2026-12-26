rm -rf /root/cmp; cd /root/los21/device/samsung/msm8976-common/sepolicy
sed -i 's/^allow mediaswcodec vendor_file:file r_file_perms;/# T813TUNE: software decoders (AV1...) load gralloc in-process; read-only made every software-decoded video fail\nallow mediaswcodec vendor_file:file rx_file_perms;/' mediaswcodec.te; cat mediaswcodec.te; cat shell.te
sed -i 's/  *$//' mediaswcodec.te
fstrim / ; df -h / | tail -1