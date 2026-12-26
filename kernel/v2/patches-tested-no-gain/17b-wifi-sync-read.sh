# Wi-Fi: do SDIO reads directly in the interrupt thread instead of handing each one to the "AR6K Async" thread and waiting.
# This is Qualcomm's own HIF_SYNC_READ path, which qcacld enables only for MDM9607. Saves two context switches per read.
[ "$OPTP" = 1 ] || exit 0
python3 - <<'PY'
p='drivers/net/wireless/qcacld-2.0/Kbuild'; s=open(p).read()
a="                -DMSM8976_TCP_PERF \\\n"; assert s.count(a)==1
open(p,'w').write(s.replace(a,a+"                -DHIF_SYNC_READ \\\n")); print('15 sync read applied')
PY