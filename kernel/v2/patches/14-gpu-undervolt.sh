# 14: live GPU undervolt. /sys/module/cpr2_gfx_regulator/parameters/uv_permille = per mille taken off every GPU CPR target (0..150). 0 = stock.
python3 - <<'PY'
p='drivers/regulator/cpr2-gfx-regulator.c'; t=open(p).read()
a='module_param_named(debug_enable, cpr_debug_enable, int, S_IRUGO | S_IWUSR);\n'
assert t.count(a)==1; t=t.replace(a,a+'''
/* T813TUNE: runtime GPU undervolt */
static int gfx_uv_permille;
module_param_named(uv_permille, gfx_uv_permille, int, S_IRUGO | S_IWUSR);
''')
b='''		gcnt = cpr_vreg->gcnt
				| (cpr_vreg->cpr_target_quot[corner][i]);
'''
assert t.count(b)==1; t=t.replace(b,'''		gcnt = cpr_vreg->gcnt
				| (cpr_vreg->cpr_target_quot[corner][i] *
				(1000 - clamp(ACCESS_ONCE(gfx_uv_permille),
					      0, 150)) / 1000);
''')
open(p,'w').write(t); print('14-gpu-undervolt applied')
PY