# 13: hard-reset the Wi-Fi chip (WLAN_EN low, needs DT v8 pinctrl-1) once at boot. A warm reboot leaves the QCA6174 in 1.8 V mode;
# it then refuses the voltage switch and the bus stays at 50 MHz high-speed instead of SDR104 (208 MHz).
[ "$OPTP" = 1 ] || exit 0
python3 - <<'PY'
p='drivers/mmc/core/core.c'; s=open(p).read()
a='''	else
		mmc_power_up(host);
	mmc_release_host(host);
	mmc_detect_change(host, 0);
}
'''
assert s.count(a)==1, s.count(a)
s=s.replace(a,'''	else
		mmc_power_up(host);
	/* T813TUNE: real power cycle for the soldered Wi-Fi chip after a warm reboot */
	if ((host->caps & MMC_CAP_NONREMOVABLE) &&
	    !strcmp(mmc_hostname(host), "mmc2")) {
		mmc_power_off(host);
		msleep(60);
		mmc_power_up(host);
		msleep(60);
		pr_info("%s: wlan chip power cycled\\n", mmc_hostname(host));
	}
	mmc_release_host(host);
	mmc_detect_change(host, 0);
}
''')
open(p,'w').write(s); print('13-wifi-boot-reset applied')
PY