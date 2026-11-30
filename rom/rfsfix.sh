#!/bin/bash
# A14 build_image rejects non-normalized paths ("rfs/msm/adsp/: not normalized") -> drop trailing slashes
cd /root/los21; F=device/samsung/msm8976-common/Android.mk
sed -i 's#^RFS_MSM_ADSP_SYMLINKS := $(TARGET_OUT)/rfs/msm/adsp/$#RFS_MSM_ADSP_SYMLINKS := $(TARGET_OUT)/rfs/msm/adsp#; s#^RFS_MSM_MPSS_SYMLINKS := $(TARGET_OUT)/rfs/msm/mpss/$#RFS_MSM_MPSS_SYMLINKS := $(TARGET_OUT)/rfs/msm/mpss#' $F
sed -i 's|@mkdir -p $(dir $@)/readonly|@mkdir -p $@/readonly|' $F
grep -n "_SYMLINKS :=\|mkdir -p" $F
