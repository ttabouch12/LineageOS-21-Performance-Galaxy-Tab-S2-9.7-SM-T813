// memfdtest: verify memfd_create + seals as used by ART JIT (dual view) and zygote (FUTURE_WRITE)
#define _GNU_SOURCE
#include <stdio.h>
#include <unistd.h>
#include <sys/syscall.h>
#include <sys/mman.h>
#include <fcntl.h>
#include <errno.h>
#include <string.h>
#ifndef F_ADD_SEALS
#define F_ADD_SEALS 1033
#define F_GET_SEALS 1034
#endif
#define F_SEAL_SHRINK 2
#define F_SEAL_GROW 4
#define F_SEAL_FUTURE_WRITE 0x10
static int fails=0;
#define CHK(c,msg) do{ if(c) printf("PASS %s\n",msg); else {printf("FAIL %s (errno %d %s)\n",msg,errno,strerror(errno)); fails++;} }while(0)
int main(void){
  int fd = syscall(279, "jit-cache", 0);
  CHK(fd>=0, "memfd_create(jit-cache,0)");
  if(fd<0) return 1;
  CHK(ftruncate(fd, 65536)==0, "ftruncate 64K");
  char *rw = mmap(NULL,65536,PROT_READ|PROT_WRITE,MAP_SHARED,fd,0);
  char *rx = mmap(NULL,65536,PROT_READ|PROT_EXEC,MAP_SHARED,fd,0);
  CHK(rw!=MAP_FAILED && rx!=MAP_FAILED, "dual view RW + RX mapping");
  strcpy(rw,"hello"); CHK(strcmp(rx,"hello")==0, "write via RW visible via RX");
  int fd2 = syscall(279, "zygote", 2 /*MFD_ALLOW_SEALING*/);
  CHK(fd2>=0 && ftruncate(fd2,4096)==0, "memfd_create(ALLOW_SEALING)+ftruncate");
  CHK(fcntl(fd2,F_ADD_SEALS,F_SEAL_SHRINK|F_SEAL_GROW|F_SEAL_FUTURE_WRITE)==0, "F_ADD_SEALS shrink|grow|future_write");
  CHK(fcntl(fd2,F_GET_SEALS)==(F_SEAL_SHRINK|F_SEAL_GROW|F_SEAL_FUTURE_WRITE), "F_GET_SEALS matches");
  CHK(mmap(NULL,4096,PROT_READ|PROT_WRITE,MAP_SHARED,fd2,0)==MAP_FAILED && errno==EPERM, "sealed: shared RW mmap refused (EPERM)");
  CHK(mmap(NULL,4096,PROT_READ,MAP_PRIVATE,fd2,0)!=MAP_FAILED, "sealed: private RO mmap allowed");
  CHK(ftruncate(fd2,8192)!=0, "sealed: grow refused");
  int fd3 = syscall(279, "noseal", 0);
  CHK(fcntl(fd3,F_ADD_SEALS,F_SEAL_GROW)!=0 && errno==EPERM, "no ALLOW_SEALING: seal refused (EPERM)");
  printf("%s (%d failures)\n", fails? "MEMFD FAIL":"MEMFD OK", fails);
  return fails;
}
