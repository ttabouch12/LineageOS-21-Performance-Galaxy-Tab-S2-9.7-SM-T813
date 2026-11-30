export RTBOFF=1 OC=1 OC72=1 OCGPU=1 OPTP=1 OPT=opt_b14.sh KB=b15 KCF="-Wno-maybe-uninitialized" DTO=/w/out6 DTV=v7
bash /out/scripts/build6.sh || exit 1
grep -n "SYSCALL_DEFINE2(memfd_create" /w/src/mm/shmem.c
echo "reuse DT v6"
bash /out/scripts/mk5.sh
