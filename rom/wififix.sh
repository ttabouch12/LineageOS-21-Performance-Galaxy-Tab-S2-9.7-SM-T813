#!/bin/bash
cd /root/los21
git -C hardware/qcom/wlan checkout -- legacy/Android.bp
F=frameworks/opt/net/wifi/libwifi_hal/Android.bp
git -C frameworks/opt/net/wifi checkout -- libwifi_hal/Android.bp
python3 - "$F" <<'PY'
import sys,re
p=sys.argv[1]; s=open(p).read()
for name in ["libwifi-hal-qcom","make-libwifi-hal-qcom"]:
    s=re.sub(r'\n(wifi_cc_prebuilt_library_static|wifi_makefile_goal) \{\n    name: "%s",.*?\n\}\n'%re.escape(name), "\n", s, flags=re.S)
s=s.replace('''            qcwcn: {
                whole_static_libs: ["libwifi-hal-qcom"],
            },''','''            qcwcn: {
                whole_static_libs: ["//hardware/qcom/wlan/legacy:libwifi-hal-qcom"],
                shared_libs: ["//hardware/qcom/wlan/legacy:libcld80211", "libcrypto"],
            },''')
open(p,'w').write(s)
PY
grep -n "legacy:" $F; sed -n '/soong_config_module_type {/,/^}/p' $F | grep -A8 '"wifi_cc_defaults"' | grep -E "shared_libs|whole_static"
# use the CAF libcld80211 everywhere (avoid duplicate in wifi apex)
sed -i 's#"//hardware/qcom/wlan/legacy:libcld80211"#"//hardware/qcom-caf/wlan:libcld80211"#' $F
L=hardware/qcom/wlan/legacy/qcwcn/wifi_hal/Android.bp
git -C hardware/qcom/wlan checkout -- legacy/qcwcn/wifi_hal/Android.bp
sed -i 's#"libcld80211"#"//hardware/qcom-caf/wlan:libcld80211"#g' $L; grep -n "cld80211" $L $F | head
# caf libcld80211 does not export its header -> give the legacy HAL the include dir
grep -q 'include_dirs: \["hardware/qcom-caf/wlan/cld80211-lib"\]' $L || sed -i '0,/name: "libwifi-hal-qcom",/s//name: "libwifi-hal-qcom",\n    include_dirs: ["hardware\/qcom-caf\/wlan\/cld80211-lib"],/' $L
grep -n -A1 'name: "libwifi-hal-qcom"' $L
