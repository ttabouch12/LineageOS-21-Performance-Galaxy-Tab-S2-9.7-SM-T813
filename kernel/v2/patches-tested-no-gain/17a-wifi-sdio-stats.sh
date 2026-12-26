# Wi-Fi: read-only bundling counters + the firmware's bundling/credit limits.
# /sys/module/wlan/parameters/{htc_ready,tx_hist,rx_hist}; histogram buckets: 1, 2-3, 4-7, 8-15, 16+ packets per SDIO transfer
[ "$OPTP" = 1 ] || exit 0
python3 - <<'PY'
R='drivers/net/wireless/qcacld-2.0/CORE/SERVICES/'
def edit(p,reps):
    s=open(R+p).read()
    for a,b in reps:
        assert s.count(a)==1,(p,s.count(a),a)
        s=s.replace(a,b)
    open(R+p,'w').write(s)
edit('HTC/htc.c',[("""        if ((0 == target->TotalTransmitCredits) || (0 == target->TargetCreditSize)) {
""","""        htc_ready[0] = target->MaxMsgsPerHTCBundle;
        htc_ready[1] = target->TotalTransmitCredits;
        htc_ready[2] = target->TargetCreditSize;
        htc_ready[3] = target->AltDataCreditSize;
        printk(KERN_INFO "wlan: HTC ready: max bundle %u, credits %u, credit size %u, alt %u\\n",
               htc_ready[0], htc_ready[1], htc_ready[2], htc_ready[3]);

        if ((0 == target->TotalTransmitCredits) || (0 == target->TargetCreditSize)) {
"""),
("extern unsigned int htc_credit_flow;\n","""extern unsigned int htc_credit_flow;
/* t813: max msgs per bundle, tx credits, credit size, alt data credit size */
static unsigned int htc_ready[4];
module_param_array(htc_ready, uint, NULL, 0444);
""")])
H="""/* t813: packets per SDIO transfer: 1, 2-3, 4-7, 8-15, 16+ (racy on purpose, statistics only) */
static unsigned int %s[5];
module_param_array(%s, uint, NULL, 0444);
#define T813_HIST(n) do { int _n = (n); if (_n > 0) %s[_n >= 16 ? 4 : ilog2(_n)]++; } while (0)

"""
edit('HTC/htc_send.c',[("""    data_len = pBundleBuffer - adf_nbuf_data(bundleBuf);
""","""    data_len = pBundleBuffer - adf_nbuf_data(bundleBuf);
    T813_HIST(data_len / pEndpoint->TxCreditSize);
"""),
("""        INC_HTC_EP_STAT(pEndpoint,TxIssued,1);
        pEndpoint->ul_outstanding_cnt++;
        UNLOCK_HTC_TX(target);

        status = HIFSend_head(target->hif_dev,
                              pEndpoint->UL_PipeID,
""","""        INC_HTC_EP_STAT(pEndpoint,TxIssued,1);
        pEndpoint->ul_outstanding_cnt++;
        UNLOCK_HTC_TX(target);
        T813_HIST(1);

        status = HIFSend_head(target->hif_dev,
                              pEndpoint->UL_PipeID,
""")])
edit('HIF/sdio/hif_sdio_recv.c',[("""    pBundleBuffer = pPacketRxBundle->pBuffer;

""","""    pBundleBuffer = pPacketRxBundle->pBuffer;
    T813_HIST(HTC_PACKET_QUEUE_DEPTH(pRecvPktQueue));

"""),
("""                /* go fetch the packet */
""","""                T813_HIST(1);
                /* go fetch the packet */
""")])
for p,n in (('HTC/htc_send.c','tx_hist'),('HIF/sdio/hif_sdio_recv.c','rx_hist')):
    s=open(R+p).read(); i=s.rindex('#include'); i=s.index('\n',i)+1
    # step out of any #if block around the last include
    j=s.find('#endif',i); k=s.find('#if',i)
    if j!=-1 and (k==-1 or j<k): i=s.index('\n',j)+1
    s=s[:i]+'#include <linux/moduleparam.h>\n#include <linux/log2.h>\n'+H%(n,n,n)+s[i:]
    open(R+p,'w').write(s)
print('14 sdio stats applied')
PY