#ifndef PROC_H
#define PROC_H

#include "types.h"

#define MAX_PROCS    64
#define STACK_SIZE   65536

typedef enum {
    PROC_FREE,
    PROC_READY,
    PROC_RUNNING,
    PROC_WAITING,
    PROC_ZOMBIE
} proc_state_t;

struct context {
    uint64 ra;
    uint64 sp;
    uint64 gp;
    uint64 tp;
    uint64 t0;
    uint64 t1;
    uint64 t2;
    uint64 s0;
    uint64 s1;
    uint64 a0;
    uint64 a1;
    uint64 a2;
    uint64 a3;
    uint64 a4;
    uint64 a5;
    uint64 a6;
    uint64 a7;
    uint64 s2;
    uint64 s3;
    uint64 s4;
    uint64 s5;
    uint64 s6;
    uint64 s7;
    uint64 s8;
    uint64 s9;
    uint64 s10;
    uint64 s11;
    uint64 t3;
    uint64 t4;
    uint64 t5;
    uint64 t6;
};

struct trapframe {
    uint64 ra;
    uint64 tp;
    uint64 t0;
    uint64 t1;
    uint64 t2;
    uint64 t3;
    uint64 t4;
    uint64 t5;
    uint64 t6;
    uint64 a0;
    uint64 a1;
    uint64 a2;
    uint64 a3;
    uint64 a4;
    uint64 a5;
    uint64 a6;
    uint64 a7;
    uint64 s0;
    uint64 s1;
    uint64 s2;
    uint64 s3;
    uint64 s4;
    uint64 s5;
    uint64 s6;
    uint64 s7;
    uint64 s8;
    uint64 s9;
    uint64 s10;
    uint64 s11;
    uint64 gp;
    uint64 epc;
    uint64 cause;
    uint64 tval;
};

struct proc {
    int pid;
    proc_state_t state;
    uint64 *kstack;
    struct context *context;
    struct trapframe *trapframe;
    uint64 pc;
    uint64 heap;
    int time_slice;
    int remaining_time;
    pte_t *pgdir;
};

void proc_init(void);
int proc_create(void (*entry)(void));
void proc_exit(int status);
void proc_switch(struct proc *next);
void scheduler(void);

extern struct proc procs[MAX_PROCS];
extern struct proc *current_proc;
extern int next_pid;

#endif
