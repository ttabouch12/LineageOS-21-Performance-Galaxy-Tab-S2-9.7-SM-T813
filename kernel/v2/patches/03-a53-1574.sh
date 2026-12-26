# A53 (little cluster) PLL max 1478.4 -> 1574.4 MHz (matches the validated DT corner + CPR tables in kernel/oc/v2)
[ "$OC" = 1 ] || exit 0
f=drivers/clk/qcom/clock-cpu-8976.c
python3 - "$f" <<'PY'
import sys,re
p=sys.argv[1]; s=open(p).read()
i=s.find('a53ss_sr_pll'); j=s.find('};',i); blk=s[i:j]
n=blk.replace('1478400000','1574400000',1)
assert n!=blk, 'max_rate 1478400000 not found in a53ss_sr_pll'
open(p,'w').write(s[:i]+n+s[j:]); print('A53 1574.4MHz source patch applied')
PY
