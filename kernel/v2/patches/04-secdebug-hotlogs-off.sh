# Samsung post-mortem logs written on every context switch / IRQ / timer into uncached RAM. Make them no-ops (perf).
[ "$OPTP" = 1 ] || exit 0
python3 - <<'PY'
import re
p='drivers/debug/sec_debug.c'; s=open(p).read(); n=0
for fn in ['void __sec_debug_task_sched_log(','void sec_debug_timer_log(','void sec_debug_irq_sched_log(','void sec_debug_irq_enterexit_log(']:
    i=s.find('\n'+fn); assert i>=0, fn
    j=s.find('{',i); k=s.find('\n\tif',j); assert k>0 and k-j<400, fn
    s=s[:k]+'\n\treturn; /* t813: hot-path debug log disabled */'+s[k:]; n+=1
open(p,'w').write(s); print('sec_debug hot logs disabled:',n)
PY
