#include "syscall.h"
#include "proc.h"
#include "types.h"
#include "vm.h"

struct spinlock uart_lock;

extern void uart_puts(const char *s);
extern char uart_getc(void);

#define CAUSE_MISALIGNED_FETCH    0x0
#define CAUSE_FETCH_ACCESS        0x1
#define CAUSE_ILLEGAL_INSTRUCTION 0x2
#define CAUSE_BREAKPOINT          0x3
#define CAUSE_MISALIGNED_LOAD     0x4
#define CAUSE_LOAD_ACCESS         0x5
#define CAUSE_MISALIGNED_STORE    0x6
#define CAUSE_STORE_ACCESS        0x7
#define CAUSE_USER_ECALL          0x8
#define CAUSE_SUPERVISOR_ECALL    0x9
#define CAUSE_MACHINE_ECALL       0xb
#define CAUSE_FETCH_PAGE_FAULT    0xc
#define CAUSE_LOAD_PAGE_FAULT     0xd
#define CAUSE_STORE_PAGE_FAULT    0xf

void syscall_init(void) {
    spin_init(&uart_lock, "uart");
    __asm__ volatile("csrw mtvec, %0" : : "r"((uint64)trap_entry));
}

uint64 sys_read(int fd, void *buf, size_t count) {
    if (fd != 0) {
        return -1;
    }
    
    spin_lock(&uart_lock);
    char *cbuf = (char *)buf;
    size_t i;
    for (i = 0; i < count; i++) {
        char c = uart_getc();
        if (c == (char)-1) {
            break;
        }
        cbuf[i] = c;
        if (c == '\n') {
            i++;
            break;
        }
    }
    spin_unlock(&uart_lock);
    return i;
}

uint64 sys_write(int fd, const void *buf, size_t count) {
    if (fd != 1 && fd != 2) {
        return -1;
    }
    
    spin_lock(&uart_lock);
    const char *cbuf = (const char *)buf;
    for (size_t i = 0; i < count; i++) {
        extern void uart_putc(char c);
        uart_putc(cbuf[i]);
    }
    spin_unlock(&uart_lock);
    return count;
}

void sys_exit(int status) {
    proc_exit(status);
}

void handle_syscall(struct trapframe *tf) {
    uint64 syscall_num = tf->a7;
    uint64 arg0 = tf->a0;
    uint64 arg1 = tf->a1;
    uint64 arg2 = tf->a2;
    
    switch (syscall_num) {
        case SYS_READ:
            tf->a0 = sys_read((int)arg0, (void *)arg1, (size_t)arg2);
            break;
        case SYS_WRITE:
            tf->a0 = sys_write((int)arg0, (const void *)arg1, (size_t)arg2);
            break;
        case SYS_EXIT:
            sys_exit((int)arg0);
            break;
        default:
            tf->a0 = -38;
            break;
    }
}

void handle_trap(struct trapframe *tf, uint64 cause, uint64 epc, uint64 tval) {
    if (cause & (1L << 63)) {
        uint64 irq = cause & 0xff;
        uart_puts("Interrupt: ");
        char buf[32];
        int i = 0;
        do {
            buf[i++] = '0' + (irq % 10);
            irq /= 10;
        } while (irq > 0 && i < 31);
        buf[i] = 0;
        for (int j = 0; j < i / 2; j++) {
            char t = buf[j];
            buf[j] = buf[i - 1 - j];
            buf[i - 1 - j] = t;
        }
        uart_puts(buf);
        uart_puts("\n");
    } else {
        switch (cause) {
            case CAUSE_USER_ECALL:
            case CAUSE_MACHINE_ECALL:
                handle_syscall(tf);
                tf->epc += 4;
                break;
            case CAUSE_FETCH_PAGE_FAULT:
            case CAUSE_LOAD_PAGE_FAULT:
            case CAUSE_STORE_PAGE_FAULT:
                handle_page_fault(epc, cause, tval);
                break;
            default:
                uart_puts("Unexpected trap: cause=");
                char buf[32];
                uint64 c = cause;
                int i = 0;
                do {
                    buf[i++] = '0' + (c % 10);
                    c /= 10;
                } while (c > 0 && i < 31);
                buf[i] = 0;
                for (int j = 0; j < i / 2; j++) {
                    char t = buf[j];
                    buf[j] = buf[i - 1 - j];
                    buf[i - 1 - j] = t;
                }
                uart_puts(buf);
                uart_puts("\n");
                break;
        }
    }
}

.global trap_entry
trap_entry:
    addi sp, sp, -288
    
    sd ra, 0(sp)
    sd tp, 8(sp)
    sd t0, 16(sp)
    sd t1, 24(sp)
    sd t2, 32(sp)
    sd t3, 40(sp)
    sd t4, 48(sp)
    sd t5, 56(sp)
    sd t6, 64(sp)
    sd a0, 72(sp)
    sd a1, 80(sp)
    sd a2, 88(sp)
    sd a3, 96(sp)
    sd a4, 104(sp)
    sd a5, 112(sp)
    sd a6, 120(sp)
    sd a7, 128(sp)
    sd s0, 136(sp)
    sd s1, 144(sp)
    sd s2, 152(sp)
    sd s3, 160(sp)
    sd s4, 168(sp)
    sd s5, 176(sp)
    sd s6, 184(sp)
    sd s7, 192(sp)
    sd s8, 200(sp)
    sd s9, 208(sp)
    sd s10, 216(sp)
    sd s11, 224(sp)
    sd gp, 232(sp)
    
    csrr t0, mepc
    sd t0, 240(sp)
    
    csrr t0, mcause
    sd t0, 248(sp)
    
    csrr t0, mtval
    sd t0, 256(sp)
    
    mv a0, sp
    ld a1, 248(sp)
    ld a2, 240(sp)
    ld a3, 256(sp)
    call handle_trap
    
    ld t0, 240(sp)
    csrw mepc, t0
    
    ld ra, 0(sp)
    ld tp, 8(sp)
    ld t0, 16(sp)
    ld t1, 24(sp)
    ld t2, 32(sp)
    ld t3, 40(sp)
    ld t4, 48(sp)
    ld t5, 56(sp)
    ld t6, 64(sp)
    ld a0, 72(sp)
    ld a1, 80(sp)
    ld a2, 88(sp)
    ld a3, 96(sp)
    ld a4, 104(sp)
    ld a5, 112(sp)
    ld a6, 120(sp)
    ld a7, 128(sp)
    ld s0, 136(sp)
    ld s1, 144(sp)
    ld s2, 152(sp)
    ld s3, 160(sp)
    ld s4, 168(sp)
    ld s5, 176(sp)
    ld s6, 184(sp)
    ld s7, 192(sp)
    ld s8, 200(sp)
    ld s9, 208(sp)
    ld s10, 216(sp)
    ld s11, 224(sp)
    ld gp, 232(sp)
    
    addi sp, sp, 288
    mret
