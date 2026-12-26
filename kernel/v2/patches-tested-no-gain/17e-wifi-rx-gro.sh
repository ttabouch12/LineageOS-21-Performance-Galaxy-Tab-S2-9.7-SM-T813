# Wi-Fi, EXPERIMENTAL: GRO in the qcacld RX thread (fewer trips up the stack, about one TCP ACK per merged packet).
# Off by default. Runtime switch for A/B tests: echo 1 > /sys/module/wlan/parameters/rx_gro
[ "$OPTP" = 1 ] || exit 0
python3 - <<'PY'
R='drivers/net/wireless/qcacld-2.0/CORE/'
def edit(p,reps):
    s=open(R+p).read()
    for a,b in reps:
        assert s.count(a)==1,(p,s.count(a),a)
        s=s.replace(a,b)
    open(R+p,'w').write(s)
edit('HDD/src/wlan_hdd_tx_rx.c',[
("""VOS_STATUS hdd_rx_packet_cbk(v_VOID_t *vosContext,
                             adf_nbuf_t rxBuf, v_U8_t staId)
{
""","""VOS_STATUS hdd_rx_packet_cbk(v_VOID_t *vosContext,
                             adf_nbuf_t rxBuf, v_U8_t staId)
{
   bool use_gro = hdd_rx_gro_usable();
"""),
("""      if (skb->next) {
         rxstat = netif_rx(skb);
      } else {
          if ((pHddCtx->cfg_ini->rx_wakelock_timeout) &&""","""      if (skb->next) {
         rxstat = use_gro ? hdd_rx_gro_receive(skb) : netif_rx(skb);
      } else {
          if ((pHddCtx->cfg_ini->rx_wakelock_timeout) &&"""),
("""             rxstat = netif_rx_ni(skb);
      }

      if (NET_RX_SUCCESS == rxstat)
         ++pAdapter->hdd_stats.hddTxRxStats.rxDelivered[cpu_index];
      else
         ++pAdapter->hdd_stats.hddTxRxStats.rxRefused[cpu_index];

      skb = skb_next;
   }

   pAdapter->dev->last_rx = jiffies;""","""             rxstat = use_gro ? hdd_rx_gro_receive(skb) : netif_rx_ni(skb);
      }

      if (NET_RX_SUCCESS == rxstat)
         ++pAdapter->hdd_stats.hddTxRxStats.rxDelivered[cpu_index];
      else
         ++pAdapter->hdd_stats.hddTxRxStats.rxRefused[cpu_index];

      skb = skb_next;
   }

   pAdapter->dev->last_rx = jiffies;"""),
])
p='HDD/src/wlan_hdd_tx_rx.c'; s=open(R+p).read()
h="""/* ---- t813: GRO for the tlshim RX thread. Only that thread touches the napi. ---- */
static bool rx_gro;
module_param(rx_gro, bool, 0644);
static struct net_device hdd_gro_dev;
static struct napi_struct hdd_gro_napi;
static bool hdd_gro_ready;

static int hdd_gro_poll(struct napi_struct *napi, int budget)
{
   return 0;
}

static bool hdd_rx_gro_usable(void)
{
   pVosSchedContext sched = get_vos_sched_ctxt();

   if (!rx_gro || !sched || current != sched->TlshimRxThread)
      return false;
   if (!hdd_gro_ready) {
      init_dummy_netdev(&hdd_gro_dev);
      netif_napi_add(&hdd_gro_dev, &hdd_gro_napi, hdd_gro_poll, 64);
      hdd_gro_ready = true;
   }
   return true;
}

static int hdd_rx_gro_receive(struct sk_buff *skb)
{
   gro_result_t ret;

   skb->next = NULL;
   local_bh_disable();
   ret = napi_gro_receive(&hdd_gro_napi, skb);
   local_bh_enable();
   return ret == GRO_DROP ? NET_RX_DROP : NET_RX_SUCCESS;
}

/* called by the RX thread when its queue is drained */
void hdd_rx_gro_flush(void)
{
   if (!hdd_gro_ready || !hdd_gro_napi.gro_count)
      return;
   local_bh_disable();
   napi_gro_flush(&hdd_gro_napi, false);
   local_bh_enable();
}

"""
i=s.index('VOS_STATUS hdd_rx_packet_cbk(v_VOID_t *vosContext,')
i=s.rindex('/**',0,i); assert s.count('hdd_rx_gro_flush')==0
s=s[:i]+h+s[i:]; open(R+p,'w').write(s)
edit('VOSS/src/vos_sched.c',[
("""static void vos_rx_from_queue(pVosSchedContext pSchedContext)
{""","""extern void hdd_rx_gro_flush(void);
static void vos_rx_from_queue(pVosSchedContext pSchedContext)
{"""),
("""   u_int16_t sta_id;

   spin_lock_bh(&pSchedContext->TlshimRxQLock);
   while (!list_empty(&pSchedContext->tlshimRxQueue)) {""","""   u_int16_t sta_id;
   unsigned int batch = 0;

   rcu_read_lock();	/* t813: held GRO skbs carry skb->dev without a reference */
   spin_lock_bh(&pSchedContext->TlshimRxQLock);
   while (!list_empty(&pSchedContext->tlshimRxQueue)) {"""),
("""           vos_free_tlshim_pkt(pSchedContext, pkt);
           spin_lock_bh(&pSchedContext->TlshimRxQLock);
   }
   spin_unlock_bh(&pSchedContext->TlshimRxQLock);
}""","""           vos_free_tlshim_pkt(pSchedContext, pkt);
           if (++batch >= 64) {	/* queue may never drain under load: bound GRO hold time and RCU section */
                   batch = 0;
                   hdd_rx_gro_flush();
                   rcu_read_unlock();
                   cond_resched();
                   rcu_read_lock();
           }
           spin_lock_bh(&pSchedContext->TlshimRxQLock);
   }
   spin_unlock_bh(&pSchedContext->TlshimRxQLock);
   hdd_rx_gro_flush();
   rcu_read_unlock();
}"""),
])
print('wifi: RX GRO applied')
PY