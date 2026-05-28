#ifndef USER_SYSCALL_H
#define USER_SYSCALL_H

#include "types.h"

#define SYS_READ    0
#define SYS_WRITE   1
#define SYS_EXIT    2
#define SYS_FORK    3

static inline uint64 syscall0(uint64 num) {
    register uint64 a7 asm("a7") = num;
    register uint64 a0 asm("a0");
    __asm__ volatile("ecall" : "=r"(a0) : "r"(a7) : "memory");
    return a0;
}

static inline uint64 syscall1(uint64 num, uint64 arg0) {
    register uint64 a7 asm("a7") = num;
    register uint64 a0 asm("a0") = arg0;
    __asm__ volatile("ecall" : "=r"(a0) : "r"(a0), "r"(a7) : "memory");
    return a0;
}

static inline uint64 syscall2(uint64 num, uint64 arg0, uint64 arg1) {
    register uint64 a7 asm("a7") = num;
    register uint64 a0 asm("a0") = arg0;
    register uint64 a1 asm("a1") = arg1;
    __asm__ volatile("ecall" : "=r"(a0) : "r"(a0), "r"(a1), "r"(a7) : "memory");
    return a0;
}

static inline uint64 syscall3(uint64 num, uint64 arg0, uint64 arg1, uint64 arg2) {
    register uint64 a7 asm("a7") = num;
    register uint64 a0 asm("a0") = arg0;
    register uint64 a1 asm("a1") = arg1;
    register uint64 a2 asm("a2") = arg2;
    __asm__ volatile("ecall" : "=r"(a0) : "r"(a0), "r"(a1), "r"(a2), "r"(a7) : "memory");
    return a0;
}

static inline int read(int fd, void *buf, size_t count) {
    return (int)syscall3(SYS_READ, fd, (uint64)buf, count);
}

static inline int write(int fd, const void *buf, size_t count) {
    return (int)syscall3(SYS_WRITE, fd, (uint64)buf, count);
}

static inline void exit(int status) {
    syscall1(SYS_EXIT, status);
}

static inline int fork(void) {
    return (int)syscall0(SYS_FORK);
}

#endif
