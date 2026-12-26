#!/bin/bash
# 11: live CPR undervolt. /sys/module/cpr_regulator/parameters/uv_apc0 and uv_apc1 = quotient units taken off the CPR target
# per corner (index 1..n; ~3.1 units = 1 mV). 0 = stock. Applied at the next frequency change. Clamped to 0..400.
set -e; cd /w/src; F=drivers/regulator/cpr-regulator.c
python3 - <<'PY'
p='drivers/regulator/cpr-regulator.c'; t=open(p).read()
a='module_param_named(debug_enable, cpr_debug_enable, int, S_IRUGO | S_IWUSR);\n'
assert t.count(a)==1
i=t.index(a)+len(a)
# put the params after the MODULE_PARM/desc that follows
t=t[:i]+'''
/* T813TUNE: runtime undervolt, quotient units removed from the CPR target per corner */
#define UV_MAX_CORNERS 16
#define UV_MAX_QUOT 400
static int cpr_uv_apc0[UV_MAX_CORNERS];
static int cpr_uv_apc1[UV_MAX_CORNERS];
module_param_array_named(uv_apc0, cpr_uv_apc0, int, NULL, S_IRUGO | S_IWUSR);
module_param_array_named(uv_apc1, cpr_uv_apc1, int, NULL, S_IRUGO | S_IWUSR);
'''+t[i:]
b='static void cpr_corner_restore(struct cpr_regulator *cpr_vreg, int corner)\n{\n'
assert t.count(b)==1
t=t.replace(b,'''static int cpr_uv_quot(struct cpr_regulator *cpr_vreg, int corner)
{
	const char *name = cpr_vreg->rdesc.name;
	int q = 0;

	if (corner < 0 || corner >= UV_MAX_CORNERS || !name)
		return 0;
	if (!strcmp(name, "apc0_corner"))
		q = ACCESS_ONCE(cpr_uv_apc0[corner]);
	else if (!strcmp(name, "apc1_corner"))
		q = ACCESS_ONCE(cpr_uv_apc1[corner]);
	return clamp(q, 0, UV_MAX_QUOT);
}

'''+b)
c='''					cpr_vreg->quot_adjust[corner]);

	/* Program the step quotient and idle clocks */'''
assert t.count(c)==1
t=t.replace(c,'''					cpr_vreg->quot_adjust[corner] -
					cpr_uv_quot(cpr_vreg, corner));

	/* Program the step quotient and idle clocks */''')
open(p,'w').write(t); print('11-cpr-undervolt applied')
PY
grep -n 'rdesc' $F | head -4