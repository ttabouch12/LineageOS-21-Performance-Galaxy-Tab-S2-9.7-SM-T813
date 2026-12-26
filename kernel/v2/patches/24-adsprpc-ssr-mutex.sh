# 24: after an ADSP restart fastrpc_device_open() locks fl->map_mutex before mutex_init() -> NULL deref, kernel panic
python3 - <<'PY'
p='drivers/char/adsprpc.c'; t=open(p).read()
i='	mutex_init(&fl->internal_map_mutex);\n	mutex_init(&fl->map_mutex);\n'
assert t.count(i)==1
t=t.replace(i,'')
a='	filp->private_data = fl;\n\n	mutex_lock(&me->smd_mutex);\n'
assert t.count(a)==1
t=t.replace(a,'	filp->private_data = fl;\n'+i+'\n	mutex_lock(&me->smd_mutex);\n')
open(p,'w').write(t); print('24-adsprpc-ssr-mutex applied')
PY
