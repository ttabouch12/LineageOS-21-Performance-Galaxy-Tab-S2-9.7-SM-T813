# Wi-Fi: after draining the mailbox, look for more packets before giving up, instead of taking a new interrupt per burst.
# Runtime switch, off by default: echo 1 > /sys/module/wlan/parameters/irq_repoll
[ "$OPTP" = 1 ] || exit 0
python3 - <<'PY'
p='drivers/net/wireless/qcacld-2.0/CORE/SERVICES/HIF/sdio/hif_sdio_recv.c'; s=open(p).read()
a="""    /* reset counter used to flag a re-scan of IRQ status registers on the target */
    pDev->RecheckIRQStatusCnt = 0;
"""
assert s.count(a)==1
s=s.replace(a,"""    /* flag a re-scan of the IRQ status registers; cleared again when no rx buffer is available */
    pDev->RecheckIRQStatusCnt = irq_repoll ? 1 : 0;
""")
b="/* Synchronousinterrupt handler, this handler kicks off all interrupt processing.*/\n"
assert s.count(b)==1
s=s.replace(b,"static bool irq_repoll;\nmodule_param(irq_repoll, bool, 0644);\n\n"+b)
if '#include <linux/moduleparam.h>' not in s:
    i=s.index('#include'); s=s[:i]+'#include <linux/moduleparam.h>\n'+s[i:]
open(p,'w').write(s); print('16 irq repoll applied')
PY