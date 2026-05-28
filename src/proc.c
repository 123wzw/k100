#include "proc.h"
#include "types.h"
#include "vm.h"

struct proc procs[MAX_PROCS];
struct proc *current_proc = NULL;
int next_pid = 1;

#define TIME_SLICE 10

extern void context_switch(struct context **old, struct context *new);

static uint8 proc_stacks[MAX_PROCS][STACK_SIZE];

void proc_init(void) {
    for (int i = 0; i < MAX_PROCS; i++) {
        procs[i].pid = 0;
        procs[i].state = PROC_FREE;
        procs[i].kstack = NULL;
        procs[i].context = NULL;
        procs[i].trapframe = NULL;
        procs[i].pc = 0;
        procs[i].heap = 0;
        procs[i].time_slice = TIME_SLICE;
        procs[i].remaining_time = TIME_SLICE;
        procs[i].pgdir = NULL;
    }
    current_proc = NULL;
}

static struct proc *alloc_proc(void) {
    for (int i = 0; i < MAX_PROCS; i++) {
        if (procs[i].state == PROC_FREE) {
            procs[i].pid = next_pid++;
            procs[i].state = PROC_READY;
            procs[i].kstack = (uint64 *)&proc_stacks[i];
            procs[i].time_slice = TIME_SLICE;
            procs[i].remaining_time = TIME_SLICE;
            procs[i].pgdir = vm_create_pgdir();
            return &procs[i];
        }
    }
    return NULL;
}

int proc_create(void (*entry)(void)) {
    struct proc *p = alloc_proc();
    if (p == NULL) {
        return -1;
    }

    p->context = (struct context *)((uint8 *)p->kstack + STACK_SIZE - sizeof(struct context));
    p->context->ra = (uint64)entry;
    p->context->sp = (uint64)p->kstack + STACK_SIZE - sizeof(struct context);
    
    p->context->s0 = 0;
    p->context->s1 = 0;
    p->context->s2 = 0;
    p->context->s3 = 0;
    p->context->s4 = 0;
    p->context->s5 = 0;
    p->context->s6 = 0;
    p->context->s7 = 0;
    p->context->s8 = 0;
    p->context->s9 = 0;
    p->context->s10 = 0;
    p->context->s11 = 0;

    p->state = PROC_READY;
    return p->pid;
}

void proc_exit(int status) {
    if (current_proc == NULL) {
        return;
    }
    
    if (current_proc->pgdir != NULL) {
        vm_free_pgdir(current_proc->pgdir);
        current_proc->pgdir = NULL;
    }
    
    current_proc->state = PROC_ZOMBIE;
    scheduler();
}

void proc_switch(struct proc *next) {
    if (current_proc == next) {
        return;
    }

    struct proc *prev = current_proc;
    current_proc = next;
    next->state = PROC_RUNNING;
    
    if (next->pgdir != NULL) {
        vm_switch(next->pgdir);
    }
    
    context_switch(&prev->context, next->context);
}

void scheduler(void) {
    struct proc *next = NULL;
    static int current_idx = 0;

    while (1) {
        int found = 0;
        for (int i = 0; i < MAX_PROCS; i++) {
            int idx = (current_idx + i + 1) % MAX_PROCS;
            if (procs[idx].state == PROC_READY) {
                next = &procs[idx];
                current_idx = idx;
                found = 1;
                break;
            }
        }

        if (found && next != NULL) {
            if (current_proc != NULL && current_proc->state == PROC_RUNNING) {
                current_proc->state = PROC_READY;
                current_proc->remaining_time = current_proc->time_slice;
            }
            next->remaining_time = next->time_slice;
            proc_switch(next);
            return;
        }
        
        if (current_proc != NULL && current_proc->state == PROC_RUNNING) {
            return;
        }
        
        __asm__ volatile("wfi");
    }
}

void timer_tick(void) {
    if (current_proc == NULL) {
        scheduler();
        return;
    }

    current_proc->remaining_time--;
    if (current_proc->remaining_time <= 0) {
        current_proc->state = PROC_READY;
        current_proc->remaining_time = current_proc->time_slice;
        scheduler();
    }
}
