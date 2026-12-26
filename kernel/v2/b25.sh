export RTBOFF=1 OC=1 OC72=1 OCGPU=1 OPTP=1 OPT=opt_b16.sh KB=b25 KCF="-Wno-maybe-uninitialized" DTO=/w/out6
bash /out/scripts/build6.sh || exit 1
bash /out/scripts/mkm.sh b25 kernel/oc/v9/dt_src.img
