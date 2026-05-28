#include "vm.h"
#include "types.h"
#include "spinlock.h"

extern char _end;

static char *page_start;
static char *page_end;

struct spinlock vm_lock;

#define MAX_PAGES 1024
static struct {
    uint8 used[MAX_PAGES];
} page_allocator;

void *alloc_page(void) {
    spin_lock(&vm_lock);
    for (int i = 0; i < MAX_PAGES; i++) {
        if (!page_allocator.used[i]) {
            page_allocator.used[i] = 1;
            spin_unlock(&vm_lock);
            void *pa = (void *)((uint64)page_start + i * PAGE_SIZE);
            for (int j = 0; j < PAGE_SIZE / 8; j++) {
                ((uint64 *)pa)[j] = 0;
            }
            return pa;
        }
    }
    spin_unlock(&vm_lock);
    return NULL;
}

void free_page(void *pa) {
    spin_lock(&vm_lock);
    uint64 offset = (uint64)pa - (uint64)page_start;
    int idx = offset / PAGE_SIZE;
    if (idx >= 0 && idx < MAX_PAGES) {
        page_allocator.used[idx] = 0;
    }
    spin_unlock(&vm_lock);
}

pte_t *vm_walk(pte_t *pgdir, uint64 va, int alloc) {
    if (va >= (1L << 39)) {
        return NULL;
    }

    pte_t *pte = &pgdir[VA2VPN2(va)];
    if (!(*pte & PTE_V)) {
        if (!alloc) return NULL;
        pte_t *child = (pte_t *)alloc_page();
        if (child == NULL) return NULL;
        *pte = PA2PTE(child) | PTE_V;
    }

    pte_t *pgtab1 = (pte_t *)PTE2PA(*pte);
    pte = &pgtab1[VA2VPN1(va)];
    if (!(*pte & PTE_V)) {
        if (!alloc) return NULL;
        pte_t *child = (pte_t *)alloc_page();
        if (child == NULL) return NULL;
        *pte = PA2PTE(child) | PTE_V;
    }

    pte_t *pgtab0 = (pte_t *)PTE2PA(*pte);
    pte = &pgtab0[VA2VPN0(va)];
    return pte;
}

int vm_map(pte_t *pgdir, uint64 va, uint64 pa, uint64 size, uint64 perm) {
    if (size == 0) {
        return -1;
    }

    uint64 start = va & ~(PAGE_SIZE - 1);
    uint64 end = (va + size - 1) & ~(PAGE_SIZE - 1);

    spin_lock(&vm_lock);
    for (uint64 a = start; a <= end; a += PAGE_SIZE) {
        pte_t *pte = vm_walk(pgdir, a, 1);
        if (pte == NULL) {
            spin_unlock(&vm_lock);
            return -1;
        }
        if (*pte & PTE_V) {
            spin_unlock(&vm_lock);
            return -1;
        }
        *pte = PA2PTE(pa + (a - start)) | PTE_V | perm;
    }
    spin_unlock(&vm_lock);
    return 0;
}

void vm_unmap(pte_t *pgdir, uint64 va, uint64 size) {
    if (size == 0) {
        return;
    }

    uint64 start = va & ~(PAGE_SIZE - 1);
    uint64 end = (va + size - 1) & ~(PAGE_SIZE - 1);

    spin_lock(&vm_lock);
    for (uint64 a = start; a <= end; a += PAGE_SIZE) {
        pte_t *pte = vm_walk(pgdir, a, 0);
        if (pte != NULL && (*pte & PTE_V)) {
            *pte = 0;
        }
    }
    spin_unlock(&vm_lock);
}

uint64 vm_translate(pte_t *pgdir, uint64 va) {
    pte_t *pte = vm_walk(pgdir, va, 0);
    if (pte == NULL || !(*pte & PTE_V)) {
        return 0;
    }
    return PTE2PA(*pte) + (va & PAGE_MASK);
}

pte_t *vm_create_pgdir(void) {
    pte_t *pgdir = (pte_t *)alloc_page();
    if (pgdir == NULL) {
        return NULL;
    }
    return pgdir;
}

void vm_free_pgdir(pte_t *pgdir) {
    for (int i = 0; i < 512; i++) {
        pte_t pte = pgdir[i];
        if (pte & PTE_V) {
            pte_t *pgtab1 = (pte_t *)PTE2PA(pte);
            for (int j = 0; j < 512; j++) {
                pte_t pte1 = pgtab1[j];
                if (pte1 & PTE_V) {
                    pte_t *pgtab0 = (pte_t *)PTE2PA(pte1);
                    free_page(pgtab0);
                }
            }
            free_page(pgtab1);
        }
    }
    free_page(pgdir);
}

void vm_switch(pte_t *pgdir) {
    uint64 satp = SATP_SV39 | ((uint64)pgdir >> 12);
    __asm__ volatile("sfence.vma zero, zero");
    __asm__ volatile("csrw satp, %0" : : "r"(satp));
    __asm__ volatile("sfence.vma zero, zero");
}

void vm_tlb_flush(void) {
    __asm__ volatile("sfence.vma zero, zero");
}

void handle_page_fault(uint64 epc, uint64 cause, uint64 tval) {
    extern void uart_puts(const char *s);
    uart_puts("Page fault at address: 0x");
    char hex[] = "0123456789abcdef";
    char buf[17];
    for (int i = 15; i >= 0; i--) {
        buf[i] = hex[tval & 0xf];
        tval >>= 4;
    }
    buf[16] = 0;
    uart_puts(buf);
    uart_puts("\n");
}

static void vm_init_pages(void) {
    page_start = (char *)(((uint64)&_end + PAGE_SIZE - 1) & ~(PAGE_SIZE - 1));
    page_end = page_start + MAX_PAGES * PAGE_SIZE;

    for (int i = 0; i < MAX_PAGES; i++) {
        page_allocator.used[i] = 0;
    }
}

void vm_init(void) {
    spin_init(&vm_lock, "vm");
    vm_init_pages();
}
