cd /root/los21
python3 - <<'P'
p='external/jemalloc_new/Android.bp';t=open(p).read()
a='''    "-DANDROID_NUM_ARENAS=1",
    // This value cannot go below 2.
    "-DANDROID_TCACHE_NSLOTS_SMALL_MAX=2",
    "-DANDROID_TCACHE_NSLOTS_LARGE=1",
]'''
b='''    // T813TUNE: svelte would mean 1 arena and no thread cache (slow with 8 cores); use the normal fast values
    "-DANDROID_ENABLE_TCACHE",
    "-DANDROID_LG_TCACHE_MAXCLASS_DEFAULT=16",
    "-DANDROID_NUM_ARENAS=2",
    "-DANDROID_TCACHE_NSLOTS_SMALL_MAX=8",
    "-DANDROID_TCACHE_NSLOTS_LARGE=16",
]'''
assert t.count(a)==1; open(p,'w').write(t.replace(a,b))
P
grep -n T813TUNE -A6 external/jemalloc_new/Android.bp; git -C external/jemalloc_new diff --stat
sed -n 24,40p vendor/lineage/config/Android.mk