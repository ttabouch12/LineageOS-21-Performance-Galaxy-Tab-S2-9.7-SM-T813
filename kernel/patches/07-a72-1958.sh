# A72 (big cluster) PLL max 1843.2 -> 1958.4 MHz (needs DT kernel/oc/v5)
[ "$OC72" = 1 ] || exit 0
python3 - <<'PY'
p='drivers/clk/qcom/clock-cpu-8976.c'; s=open(p).read()
i=s.find('static struct pll_clk a72ss_hf_pll = {'); j=s.find('};\n',s.find('CLK_INIT(a72ss_hf_pll.c)',i))
b=s[i:j]; n=b.replace('.max_rate = 1843200000,','.max_rate = 1958400000,',1); assert n!=b
open(p,'w').write(s[:i]+n+s[j:]); print('A72 PLL max 1958.4 applied')
PY
