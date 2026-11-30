# GPU gfx3d: add 720 MHz = gpll6 (1080) / 1.5  (needs DT kernel/oc/v6)
[ "$OCGPU" = 1 ] || exit 0
python3 - <<'PY'
p='drivers/clk/qcom/clock-gcc-8976.c'; s=open(p).read()
a="	F( 600000000,    gpll4_gfx3d,    2,    0,     0),\n	F_END"
assert a in s
s=s.replace(a,"	F( 600000000,    gpll4_gfx3d,    2,    0,     0),\n	F( 720000000,    gpll6_gfx3d,  1.5,    0,     0),\n	F_END",1)
open(p,'w').write(s); print('GPU 720 clk entry applied')
PY
python3 - <<'PY'
p='drivers/clk/qcom/clock-gcc-8976.c'; s=open(p).read()
a="NOMINAL, 432000000, NOM_PLUS, 480000000,\n\t\t\t\tHIGH, 600000000),\n\t\t.ops = &clk_ops_branch,\n\t\tCLK_INIT(gcc_oxili_gfx3d_clk.c),"
assert a in s, 'oxili fmax anchor'
s=s.replace(a,a.replace('HIGH, 600000000','HIGH, 720000000'),1); open(p,'w').write(s); print('GPU oxili branch fmax 720 applied')
PY
