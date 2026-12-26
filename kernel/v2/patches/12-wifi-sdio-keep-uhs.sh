# Wi-Fi: keep the SDIO card powered over suspend while the WLAN driver is unloaded (Wi-Fi off).
# Without this the host is power-cycled but the chip is not: it stays in 1.8 V mode, refuses CMD11 on resume,
# and the bus comes back as 50 MHz / 3.3 V high-speed instead of SDR104. Samsung fixed this for the T713 only.
[ "$OPTP" = 1 ] || exit 0
python3 - <<'PY'
p='drivers/net/wireless/cnss/cnss_sdio.c'; s=open(p).read()
A='#if defined (CONFIG_SEC_GTS28VEWIFI_PROJECT)'
B='#if defined (CONFIG_SEC_GTS28VEWIFI_PROJECT) || defined (CONFIG_SEC_GTS210VEWIFI_PROJECT)'
def once(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
once(A+'\nstatic int __cnss_set_mmc_keep_power_flag(struct sdio_func *func)\n{\n',
     B+'\nstatic int __cnss_set_mmc_keep_power_flag(struct sdio_func *func)\n{\n\tif (!func)\n\t\treturn 0;\n')
once(A+'\n\tstruct sdio_func *func = NULL;', B+'\n\tstruct sdio_func *func = NULL;')
once(A+'\n\t\tfunc = cnss_pdata->cnss_sdio_info.func;', B+'\n\t\tfunc = cnss_pdata->cnss_sdio_info.func;')
open(p,'w').write(s); print('wifi: SDIO keep-power applied')
PY