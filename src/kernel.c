#include "types.h"
#include "proc.h"
#include "syscall.h"
#include "vm.h"

void uart_init(void);
void uart_putc(char c);
void uart_puts(const char *s);

static void test_process1(void) {
    while (1) {
        uart_puts("Process 1: Running\n");
        for (volatile int i = 0; i < 1000000; i++);
    }
}

static void test_process2(void) {
    while (1) {
        uart_puts("Process 2: Running\n");
        for (volatile int i = 0; i < 1000000; i++);
    }
}

static void test_process3(void) {
    while (1) {
        uart_puts("Process 3: Running\n");
        for (volatile int i = 0; i < 1000000; i++);
    }
}

void kernel_main(void) {
    uart_init();
    uart_puts("\n=== Formally Verified RISC-V Microkernel ===\n");
    uart_puts("Kernel starting...\n");

    vm_init();
    uart_puts("Virtual memory initialized\n");

    proc_init();
    uart_puts("Process manager initialized\n");

    syscall_init();
    uart_puts("Syscall handler initialized\n");

    uart_puts("Creating test processes...\n");
    proc_create(test_process1);
    proc_create(test_process2);
    proc_create(test_process3);
    uart_puts("Test processes created\n");

    uart_puts("Starting scheduler...\n");
    scheduler();

    while (1) {
        __asm__ volatile("wfi");
    }
}

#define UART_BASE 0x10000000
#define UART_REG(reg) ((volatile uint32 *)(UART_BASE + (reg)))

#define UART_RBR 0x00
#define UART_THR 0x00
#define UART_IER 0x01
#define UART_FCR 0x02
#define UART_LCR 0x03
#define UART_MCR 0x04
#define UART_LSR 0x05
#define UART_MSR 0x06

void uart_init(void) {
    *UART_REG(UART_IER) = 0x00;
    *UART_REG(UART_LCR) = 0x80;
    *UART_REG(UART_RBR) = 0x03;
    *UART_REG(UART_IER) = 0x00;
    *UART_REG(UART_LCR) = 0x03;
    *UART_REG(UART_FCR) = 0x07;
    *UART_REG(UART_MCR) = 0x03;
}

void uart_putc(char c) {
    while ((*UART_REG(UART_LSR) & 0x20) == 0);
    *UART_REG(UART_THR) = c;
}

void uart_puts(const char *s) {
    extern struct spinlock uart_lock;
    if (uart_lock.name != NULL) {
        spin_lock(&uart_lock);
    }
    while (*s) {
        uart_putc(*s++);
    }
    if (uart_lock.name != NULL) {
        spin_unlock(&uart_lock);
    }
}

char uart_getc(void) {
    if ((*UART_REG(UART_LSR) & 0x01) == 0) {
        return -1;
    }
    return *UART_REG(UART_RBR);
}
