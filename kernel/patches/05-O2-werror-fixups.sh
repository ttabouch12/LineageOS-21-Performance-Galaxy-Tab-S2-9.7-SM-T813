# -O2 exposes GCC 4.9 false-positive maybe-uninitialized warnings in qcacld (-Werror, re-enabled via EXTRA_CFLAGS)
[ "$OPTP" = 1 ] || exit 0
k=drivers/net/wireless/qcacld-2.0/Kbuild
sed -i 's/^EXTRA_CFLAGS += -Wmaybe-uninitialized/EXTRA_CFLAGS += -Wno-maybe-uninitialized/' $k && grep -q 'EXTRA_CFLAGS += -Wno-maybe-uninitialized' $k && echo "O2 fixup: qcacld"
