#include "spinlock.h"
#include "proc.h"

void spin_init(struct spinlock *lock, char *name) {
    lock->locked = 0;
    lock->name = name;
}

void spin_lock(struct spinlock *lock) {
    __sync_synchronize();
    while (atomic_xchg(&lock->locked, 1) != 0)
        ;
    __sync_synchronize();
}

void spin_unlock(struct spinlock *lock) {
    __sync_synchronize();
    atomic_xchg(&lock->locked, 0);
    __sync_synchronize();
}

int spin_holding(struct spinlock *lock) {
    return lock->locked != 0;
}
