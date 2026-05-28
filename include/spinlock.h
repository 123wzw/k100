#ifndef SPINLOCK_H
#define SPINLOCK_H

#include "types.h"

struct spinlock {
    volatile uint32 locked;
    char *name;
};

void spin_init(struct spinlock *lock, char *name);
void spin_lock(struct spinlock *lock);
void spin_unlock(struct spinlock *lock);
int spin_holding(struct spinlock *lock);

static inline void __sync_synchronize(void) {
    __asm__ volatile("fence iorw,iorw" : : : "memory");
}

static inline uint32 atomic_xchg(volatile uint32 *addr, uint32 newval) {
    uint32 old;
    __asm__ volatile(
        "amoswap.w %0, %2, (%1)"
        : "=r"(old)
        : "r"(addr), "r"(newval)
        : "memory"
    );
    return old;
}

#endif
