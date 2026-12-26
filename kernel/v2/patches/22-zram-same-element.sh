#!/bin/bash
# 22: zram stores pages that are one repeated 8-byte value (not only all-zero pages) without compressing them.
# Backport of torvalds/linux 8e19d540d107 "zram: extend zero pages to same element pages" (v4.12).
# The value is kept in table[].handle while the ZRAM_ZERO flag is set; zero_pages now counts both kinds.
# Run inside the kernel source dir.
[ -f drivers/block/zram/zram_drv.c ] || { echo "22-zram: run inside kernel source"; exit 1; }
python3 - <<'PY'
import sys
p='drivers/block/zram/zram_drv.c'; s=open(p).read()
def r(a,b):
    global s
    if s.count(a)!=1: sys.exit('22-zram: anchor %d x: %r'%(s.count(a),a[:70]))
    s=s.replace(a,b)
r('''static int page_zero_filled(void *ptr)
{
	unsigned int pos;
	unsigned long *page;

	page = (unsigned long *)ptr;

	for (pos = 0; pos != PAGE_SIZE / sizeof(*page); pos++) {
		if (page[pos])
			return 0;
	}

	return 1;
}

static void handle_zero_page(struct bio_vec *bvec)
{
	struct page *page = bvec->bv_page;
	void *user_mem;

	user_mem = kmap_atomic(page);
	if (is_partial_io(bvec))
		memset(user_mem + bvec->bv_offset, 0, bvec->bv_len);
	else
		clear_page(user_mem);
''','''static bool page_same_filled(void *ptr, unsigned long *element)
{
	unsigned int pos;
	unsigned long *page = ptr;
	unsigned long val = page[0];

	for (pos = 1; pos != PAGE_SIZE / sizeof(*page); pos++) {
		if (page[pos] != val)
			return false;
	}

	*element = val;
	return true;
}

/* ptr and len are at least sector aligned */
static void zram_fill_page(char *ptr, unsigned long len, unsigned long value)
{
	unsigned long i, *page = (unsigned long *)ptr;

	if (likely(value == 0)) {
		memset(ptr, 0, len);
		return;
	}
	for (i = 0; i < len / sizeof(*page); i++)
		page[i] = value;
}

static void handle_same_page(struct bio_vec *bvec, unsigned long element)
{
	struct page *page = bvec->bv_page;
	void *user_mem;

	user_mem = kmap_atomic(page);
	zram_fill_page(user_mem + bvec->bv_offset, bvec->bv_len, element);
''')
r('''	if (unlikely(!handle)) {
		/*
		 * No memory is allocated for zero filled pages.
		 * Simply clear zero page flag.
		 */
		if (zram_test_flag(meta, index, ZRAM_ZERO)) {
			zram_clear_flag(meta, index, ZRAM_ZERO);
			atomic64_dec(&zram->stats.zero_pages);
		}
		return;
	}
''','''	/*
	 * No memory is allocated for same element filled pages.
	 * Simply clear the flag and the element.
	 */
	if (zram_test_flag(meta, index, ZRAM_ZERO)) {
		zram_clear_flag(meta, index, ZRAM_ZERO);
		meta->table[index].handle = 0;
		atomic64_dec(&zram->stats.zero_pages);
		return;
	}

	if (unlikely(!handle))
		return;
''')
r('''	if (!handle || zram_test_flag(meta, index, ZRAM_ZERO)) {
		clear_page(mem);
''','''	if (!handle || zram_test_flag(meta, index, ZRAM_ZERO)) {
		/* handle is the element of a same filled page, or 0 */
		zram_fill_page(mem, PAGE_SIZE, handle);
''')
r('''			zram_test_flag(meta, index, ZRAM_ZERO)) {
		bit_spin_unlock(ZRAM_ACCESS, &meta->table[index].value);
		handle_zero_page(bvec);
''','''			zram_test_flag(meta, index, ZRAM_ZERO)) {
		unsigned long element = meta->table[index].handle;

		bit_spin_unlock(ZRAM_ACCESS, &meta->table[index].value);
		handle_same_page(bvec, element);
''')
r('	if (page_zero_filled(uncmem)) {\n','	if (page_same_filled(uncmem, &element)) {\n')
r('''		zram_set_flag(meta, index, ZRAM_ZERO);
		bit_spin_unlock''','''		zram_set_flag(meta, index, ZRAM_ZERO);
		meta->table[index].handle = element;
		bit_spin_unlock''')
i=s.index('static int zram_bvec_write('); j=s.index('\tsize_t clen',i) if '\tsize_t clen' in s[i:i+900] else s.index('{\n',i)+2
s=s[:j]+'\tunsigned long element;\n'+s[j:]
# table teardown: the element is not a zsmalloc handle
i=s.index('static void zram_meta_free('); a='		if (!handle)\n'; j=s.index(a,i)
s=s[:j]+'''		/* same element pages: "handle" is the element, nothing to free */
		if (!handle || (meta->table[index].value & BIT(ZRAM_ZERO)))
'''+s[j+len(a):]
open(p,'w').write(s); print('zram same element pages applied')
PY