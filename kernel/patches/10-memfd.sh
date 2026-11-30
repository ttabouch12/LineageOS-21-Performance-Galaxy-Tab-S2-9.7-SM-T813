#!/bin/bash
# 10-memfd: backport memfd_create(2) + shmem file sealing (incl. F_SEAL_FUTURE_WRITE) to 3.10.
# Why: Android 14 ART JIT code cache, JIT profiles and Perfetto all need memfd. Without it the JIT is
# disabled system-wide (no jit maps in any process) -> non-AOT code interpreted, no profiles.
# Based on upstream 3.17 (9183df25 shm: add memfd_create, 40e041a2 shm: add sealing API) + 5.1 (ab3948f5 F_SEAL_FUTURE_WRITE),
# simplified: F_SEAL_WRITE refuses (EBUSY) while writable shared mappings exist instead of waiting for pins.
set -e; cd /w/src
python3 - <<'PY'
import re,sys
def sub(path, old, new, count=1):
    s=open(path).read()
    if old not in s: sys.exit("10-memfd: anchor not found in %s: %r" % (path, old[:60]))
    s=s.replace(old,new,count); open(path,'w').write(s)

open('include/uapi/linux/memfd.h','w').write('''#ifndef _UAPI_LINUX_MEMFD_H
#define _UAPI_LINUX_MEMFD_H
/* flags for memfd_create(2) (unsigned int) */
#define MFD_CLOEXEC		0x0001U
#define MFD_ALLOW_SEALING	0x0002U
#endif /* _UAPI_LINUX_MEMFD_H */
''')
sub('include/uapi/linux/fcntl.h', '#define F_GETPIPE_SZ	(F_LINUX_SPECIFIC_BASE + 8)\n',
'''#define F_GETPIPE_SZ	(F_LINUX_SPECIFIC_BASE + 8)

/* Set/Get seals (memfd) */
#define F_ADD_SEALS	(F_LINUX_SPECIFIC_BASE + 9)
#define F_GET_SEALS	(F_LINUX_SPECIFIC_BASE + 10)
#define F_SEAL_SEAL	0x0001	/* prevent further seals from being set */
#define F_SEAL_SHRINK	0x0002	/* prevent file from shrinking */
#define F_SEAL_GROW	0x0004	/* prevent file from growing */
#define F_SEAL_WRITE	0x0008	/* prevent writes */
#define F_SEAL_FUTURE_WRITE	0x0010	/* prevent future writes while mapped */
''')
# shmem_inode_info.seals + prototype
s=open('include/linux/shmem_fs.h').read()
s=re.sub(r'(struct shmem_inode_info \{\n)', r'\1\tunsigned int\t\tseals;\t\t/* shmem seals */\n', s, 1)
s=s.replace('extern int shmem_unuse(', 'extern int shmem_fcntl(struct file *file, unsigned int cmd, unsigned long arg);\nextern int shmem_unuse(',1)
open('include/linux/shmem_fs.h','w').write(s)
if 'seals;' not in s or 'shmem_fcntl' not in s: sys.exit("10-memfd: shmem_fs.h edit failed")

M='mm/shmem.c'
sub(M, '#include <linux/magic.h>\n', '#include <linux/magic.h>\n#include <linux/syscalls.h>\n#include <linux/fcntl.h>\n#include <uapi/linux/memfd.h>\n')
sub(M, '\t\tmemset(info, 0, (char *)inode - (char *)info);\n',
       '\t\tmemset(info, 0, (char *)inode - (char *)info);\n\t\tinfo->seals = F_SEAL_SEAL;\n')
sub(M, '''	if (S_ISREG(inode->i_mode) && (attr->ia_valid & ATTR_SIZE)) {
		loff_t oldsize = inode->i_size;
		loff_t newsize = attr->ia_size;
''','''	if (S_ISREG(inode->i_mode) && (attr->ia_valid & ATTR_SIZE)) {
		loff_t oldsize = inode->i_size;
		loff_t newsize = attr->ia_size;
		struct shmem_inode_info *sinfo = SHMEM_I(inode);

		/* protected by i_mutex */
		if ((newsize < oldsize && (sinfo->seals & F_SEAL_SHRINK)) ||
		    (newsize > oldsize && (sinfo->seals & F_SEAL_GROW)))
			return -EPERM;
''')
sub(M, '''static int shmem_mmap(struct file *file, struct vm_area_struct *vma)
{
	file_accessed(file);''','''static int shmem_mmap(struct file *file, struct vm_area_struct *vma)
{
	struct shmem_inode_info *sinfo = SHMEM_I(file_inode(file));

	if (sinfo->seals & (F_SEAL_WRITE | F_SEAL_FUTURE_WRITE)) {
		/* no new writable shared mappings */
		if ((vma->vm_flags & VM_SHARED) && (vma->vm_flags & VM_WRITE))
			return -EPERM;
		/* and no mprotect() upgrade to writable later */
		if (vma->vm_flags & VM_SHARED)
			vma->vm_flags &= ~(VM_MAYWRITE);
	}
	file_accessed(file);''')
sub(M, '''	struct inode *inode = mapping->host;
	pgoff_t index = pos >> PAGE_CACHE_SHIFT;
	return shmem_getpage(inode, index, pagep, SGP_WRITE, NULL);''','''	struct inode *inode = mapping->host;
	struct shmem_inode_info *sinfo = SHMEM_I(inode);
	pgoff_t index = pos >> PAGE_CACHE_SHIFT;

	/* i_mutex is held by caller */
	if (unlikely(sinfo->seals & (F_SEAL_WRITE | F_SEAL_FUTURE_WRITE)))
		return -EPERM;
	if (unlikely(sinfo->seals & F_SEAL_GROW) && pos + len > inode->i_size)
		return -EPERM;
	return shmem_getpage(inode, index, pagep, SGP_WRITE, NULL);''')
sub(M, '''	mutex_lock(&inode->i_mutex);

	if (mode & FALLOC_FL_PUNCH_HOLE) {
		struct address_space *mapping = file->f_mapping;''','''	mutex_lock(&inode->i_mutex);

	if ((mode & FALLOC_FL_PUNCH_HOLE) &&
	    (SHMEM_I(inode)->seals & (F_SEAL_WRITE | F_SEAL_FUTURE_WRITE))) {
		error = -EPERM;
		goto out;
	}
	if (!(mode & FALLOC_FL_KEEP_SIZE) && offset + len > inode->i_size &&
	    (SHMEM_I(inode)->seals & F_SEAL_GROW)) {
		error = -EPERM;
		goto out;
	}

	if (mode & FALLOC_FL_PUNCH_HOLE) {
		struct address_space *mapping = file->f_mapping;''')
s=open(M).read()
if '\nout:\n' not in s[s.find('static long shmem_fallocate'):s.find('static long shmem_fallocate')+6000]:
    sys.exit("10-memfd: shmem_fallocate has no out: label")
# seals API + syscall, placed right before the !CONFIG_SHMEM branch (all shmem symbols defined above)
sub(M, '#else /* !CONFIG_SHMEM */\n', r'''/* ---- memfd + sealing (backport) ---- */
#define F_ALL_SEALS (F_SEAL_SEAL | F_SEAL_SHRINK | F_SEAL_GROW | F_SEAL_WRITE | F_SEAL_FUTURE_WRITE)

static int shmem_add_seals(struct file *file, unsigned int seals)
{
	struct inode *inode = file_inode(file);
	struct shmem_inode_info *info = SHMEM_I(inode);
	int error;

	if (file->f_op != &shmem_file_operations)
		return -EINVAL;
	if (!(file->f_mode & FMODE_WRITE))
		return -EPERM;
	if (seals & ~(unsigned int)F_ALL_SEALS)
		return -EINVAL;

	mutex_lock(&inode->i_mutex);
	if (info->seals & F_SEAL_SEAL) {
		error = -EPERM;
		goto unlock;
	}
	if ((seals & F_SEAL_WRITE) && !(info->seals & F_SEAL_WRITE)) {
		/* simplified vs upstream: refuse while writable shared mappings exist */
		if (mapping_writably_mapped(file->f_mapping)) {
			error = -EBUSY;
			goto unlock;
		}
	}
	info->seals |= seals;
	error = 0;
unlock:
	mutex_unlock(&inode->i_mutex);
	return error;
}

static int shmem_get_seals(struct file *file)
{
	if (file->f_op != &shmem_file_operations)
		return -EINVAL;
	return SHMEM_I(file_inode(file))->seals;
}

int shmem_fcntl(struct file *file, unsigned int cmd, unsigned long arg)
{
	switch (cmd) {
	case F_ADD_SEALS:
		if (arg > UINT_MAX)
			return -EINVAL;
		return shmem_add_seals(file, arg);
	case F_GET_SEALS:
		return shmem_get_seals(file);
	default:
		return -EINVAL;
	}
}

#define MFD_NAME_PREFIX "memfd:"
#define MFD_NAME_PREFIX_LEN (sizeof(MFD_NAME_PREFIX) - 1)
#define MFD_NAME_MAX_LEN (NAME_MAX - MFD_NAME_PREFIX_LEN)
#define MFD_ALL_FLAGS (MFD_CLOEXEC | MFD_ALLOW_SEALING)

SYSCALL_DEFINE2(memfd_create, const char __user *, uname, unsigned int, flags)
{
	struct shmem_inode_info *info;
	struct file *file;
	int fd, error;
	char *name;
	long len;

	if (flags & ~(unsigned int)MFD_ALL_FLAGS)
		return -EINVAL;

	len = strnlen_user(uname, MFD_NAME_MAX_LEN + 1);
	if (len <= 0)
		return -EFAULT;
	if (len > MFD_NAME_MAX_LEN + 1)
		return -EINVAL;

	name = kmalloc(len + MFD_NAME_PREFIX_LEN, GFP_KERNEL);
	if (!name)
		return -ENOMEM;
	strcpy(name, MFD_NAME_PREFIX);
	if (copy_from_user(&name[MFD_NAME_PREFIX_LEN], uname, len)) {
		error = -EFAULT;
		goto err_name;
	}
	/* terminating-zero may have changed after strnlen_user() returned */
	if (name[len + MFD_NAME_PREFIX_LEN - 1]) {
		error = -EFAULT;
		goto err_name;
	}

	fd = get_unused_fd_flags((flags & MFD_CLOEXEC) ? O_CLOEXEC : 0);
	if (fd < 0) {
		error = fd;
		goto err_name;
	}

	file = shmem_file_setup(name, 0, VM_NORESERVE);
	if (IS_ERR(file)) {
		error = PTR_ERR(file);
		goto err_fd;
	}
	info = SHMEM_I(file_inode(file));
	file->f_mode |= FMODE_LSEEK | FMODE_PREAD | FMODE_PWRITE;
	file->f_flags |= O_RDWR | O_LARGEFILE;
	if (flags & MFD_ALLOW_SEALING)
		info->seals &= ~F_SEAL_SEAL;

	fd_install(fd, file);
	kfree(name);
	return fd;

err_fd:
	put_unused_fd(fd);
err_name:
	kfree(name);
	return error;
}

#else /* !CONFIG_SHMEM */
''')
# fcntl dispatch
sub('fs/fcntl.c', '\tcase F_SETPIPE_SZ:', '\tcase F_ADD_SEALS:\n\tcase F_GET_SEALS:\n\t\terr = shmem_fcntl(filp, cmd, arg);\n\t\tbreak;\n\tcase F_SETPIPE_SZ:')
s=open('fs/fcntl.c').read()
if '#include <linux/shmem_fs.h>' not in s:
    s=s.replace('#include <linux/pipe_fs_i.h>','#include <linux/pipe_fs_i.h>\n#include <linux/shmem_fs.h>',1)
    if '#include <linux/shmem_fs.h>' not in s: s=s.replace('#include <linux/fs.h>','#include <linux/fs.h>\n#include <linux/shmem_fs.h>',1)
open('fs/fcntl.c','w').write(s)
# syscall tables
sub('include/linux/syscalls.h', 'asmlinkage long sys_getrandom(', 'asmlinkage long sys_memfd_create(const char __user *uname_ptr, unsigned int flags);\nasmlinkage long sys_getrandom(')
sub('include/uapi/asm-generic/unistd.h', '#undef __NR_syscalls\n#define __NR_syscalls 279\n',
    '#define __NR_memfd_create 279\n__SYSCALL(__NR_memfd_create, sys_memfd_create)\n\n#undef __NR_syscalls\n#define __NR_syscalls 280\n')
sub('arch/arm64/include/asm/unistd32.h', '__SYSCALL(__NR_getrandom, sys_getrandom)\n',
    '__SYSCALL(__NR_getrandom, sys_getrandom)\n#define __NR_memfd_create 385\n__SYSCALL(__NR_memfd_create, sys_memfd_create)\n')
sub('arch/arm64/include/asm/unistd.h', '#define __NR_compat_syscalls		385', '#define __NR_compat_syscalls		386')
s=open('kernel/sys_ni.c').read()
if 'sys_memfd_create' not in s:
    s=s.replace('cond_syscall(sys_getrandom);','cond_syscall(sys_getrandom);\ncond_syscall(sys_memfd_create);',1)
    if 'sys_memfd_create' not in s: s+='\ncond_syscall(sys_memfd_create);\n'
open('kernel/sys_ni.c','w').write(s)
print("10-memfd: applied")
PY
