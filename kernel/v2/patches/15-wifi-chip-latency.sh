# 15: Wi-Fi chip latency switches, read when the driver loads (toggle Wi-Fi to apply). /sys/module/wlan/parameters/
#   rx_bundle   : packets the firmware may collect before handing them over (64 = driver default, 0 = no receive bundling)
#   chip_nosleep: 1 = tell the QCA6174 not to sleep (Qualcomm's CONFIG_DISABLE_SLEEP_BMI_OPTION, made switchable)
[ "$OPTP" = 1 ] || exit 0
python3 - <<'PY'
import re
r='drivers/net/wireless/qcacld-2.0/CORE/'
p=r+'SERVICES/HTC/htc.c'; t=open(p).read()
def one(a,b):
    global t
    assert t.count(a)==1,(t.count(a),a); t=t.replace(a,b)
one('#include "htc_api.h"\n','#include "htc_api.h"\n#include <linux/module.h>\n\nstatic int htc_rx_bundle = HTC_MAX_MSG_PER_BUNDLE_RX;\nmodule_param_named(rx_bundle, htc_rx_bundle, int, 0644);\n')
one('        if (HTC_ENABLE_BUNDLE(target)) {\n            pSetupComp->SetupFlags |=','        if (HTC_ENABLE_BUNDLE(target) && htc_rx_bundle > 0) {\n            pSetupComp->SetupFlags |=')
one('        pSetupComp->MaxMsgsPerBundledRecv = HTC_MAX_MSG_PER_BUNDLE_RX;','        pSetupComp->MaxMsgsPerBundledRecv =\n                clamp(htc_rx_bundle, 0, HTC_MAX_MSG_PER_BUNDLE_RX);')
open(p,'w').write(t)
p=r+'SERVICES/BMI/ol_fw.c'; t=open(p).read()
m=re.search(r'#ifdef CONFIG_DISABLE_SLEEP_BMI_OPTION\n(.*?)#endif\n',t[t.index('hi_acs_flags),')-1500:],re.S); assert m
blk=m.group(0); assert t.count(blk)==1
t=t.replace(blk,'\t\tif (wlan_chip_nosleep) {\n\t\tu_int32_t value = 0;\n\n'+m.group(1).strip('\n')+'\n\t\t}\n')
i=t.index('static A_STATUS\nol_sdio_extra_initialization') if 'static A_STATUS\nol_sdio_extra_initialization' in t else None
if i is None:
    j=t.index(blk.split('\n')[2] if False else 'if (wlan_chip_nosleep)'); k=t.rfind('\n}\n',0,j); i=k+3
t=t[:i]+'\nstatic int wlan_chip_nosleep;\nmodule_param_named(chip_nosleep, wlan_chip_nosleep, int, 0644);\n\n'+t[i:]
if '#include <linux/module.h>' not in t: t=t.replace('#include','#include <linux/module.h>\n#include',1)
open(p,'w').write(t); print('15-wifi-chip-latency applied')
PY
grep -rn 'HIF_MBOX_SLEEP_WAR\|DISABLE_SLEEP_BMI' drivers/net/wireless/qcacld-2.0/Kbuild