#ifndef SYSCALL_H
#define SYSCALL_H

#include "types.h"
#include "spinlock.h"

#define SYS_READ    0
#define SYS_WRITE   1
#define SYS_EXIT    2
#define SYS_FORK    3

extern struct spinlock uart_lock;

void syscall_init(void);

uint64 sys_read(int fd, void *buf, size_t count);
uint64 sys_write(int fd, const void *buf, size_t count);
void sys_exit(int status);

void handle_syscall(struct trapframe *tf);

#endif
