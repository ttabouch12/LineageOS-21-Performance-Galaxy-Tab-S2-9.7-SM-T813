# Wi-Fi: make the best-effort TX batch size tunable. MSM8976_TCP_PERF lowered it to 8 frames per batch (credit threshold 9);
# every other SDIO platform uses 16 frames (threshold 17). Defaults here stay 9/8.
# echo 16 > /sys/module/wlan/parameters/be_send_limit ; echo 17 > /sys/module/wlan/parameters/be_credit_thresh
[ "$OPTP" = 1 ] || exit 0
python3 - <<'PY'
p='drivers/net/wireless/qcacld-2.0/CORE/CLD_TXRX/TXRX/ol_tx_sched.c'; s=open(p).read()
a="""    /* is there enough credit for the selected category? */
    if (credit < category->specs.credit_threshold) {
"""
assert s.count(a)==1
s=s.replace(a,"""    if (category == &scheduler->categories[OL_TX_SCHED_WRR_ADV_CAT_BE]) {
        category->specs.credit_threshold = clamp_t(uint, be_credit_thresh, 1, 17);
        category->specs.send_limit = clamp_t(uint, be_send_limit, 1, 32);
    }
"""+a)
b="""static int
ol_tx_sched_select_batch_wrr_adv(
"""
assert s.count(b)==1
i=s.rindex('/*',0,s.index(b))
s=s[:i]+"""static uint be_credit_thresh = OL_TX_SCHED_WRR_ADV_BE_CREDIT_THRESHOLD;
module_param(be_credit_thresh, uint, 0644);
static uint be_send_limit = OL_TX_SCHED_WRR_ADV_BE_SEND_LIMIT;
module_param(be_send_limit, uint, 0644);

"""+s[i:]
i=s.index('#include'); s=s[:i]+'#include <linux/kernel.h>\n#include <linux/moduleparam.h>\n'+s[i:]
open(p,'w').write(s); print('17 tx sched params applied')
PY