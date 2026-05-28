#ifndef VM_H
#define VM_H

#include "types.h"
#include "proc.h"

#define PAGE_SIZE       4096
#define PAGE_SHIFT      12
#define PAGE_MASK       (PAGE_SIZE - 1)

#define PTE_V           (1L << 0)
#define PTE_R           (1L << 1)
#define PTE_W           (1L << 2)
#define PTE_X           (1L << 3)
#define PTE_U           (1L << 4)
#define PTE_G           (1L << 5)
#define PTE_A           (1L << 6)
#define PTE_D           (1L << 7)

#define PTE_PPN_SHIFT   10

#define VA_VPN0_SHIFT   12
#define VA_VPN1_SHIFT   21
#define VA_VPN2_SHIFT   30

#define VPN_MASK        0x1FF

#define SATP_SV39       (8L << 60)

#define PA2PTE(pa)      ((((uint64)pa) >> 12) << PTE_PPN_SHIFT)
#define PTE2PA(pte)     (((pte) >> PTE_PPN_SHIFT) << 12)

#define VA2VPN0(va)     ((((uint64)(va)) >> VA_VPN0_SHIFT) & VPN_MASK)
#define VA2VPN1(va)     ((((uint64)(va)) >> VA_VPN1_SHIFT) & VPN_MASK)
#define VA2VPN2(va)     ((((uint64)(va)) >> VA_VPN2_SHIFT) & VPN_MASK)

typedef uint64 pte_t;

typedef struct {
    pte_t *root;
    uint64 size;
} page_table_t;

void vm_init(void);
pte_t *vm_create_pgdir(void);
void vm_free_pgdir(pte_t *pgdir);
int vm_map(pte_t *pgdir, uint64 va, uint64 pa, uint64 size, uint64 perm);
void vm_unmap(pte_t *pgdir, uint64 va, uint64 size);
uint64 vm_translate(pte_t *pgdir, uint64 va);
pte_t *vm_walk(pte_t *pgdir, uint64 va, int alloc);
void vm_switch(pte_t *pgdir);
void vm_tlb_flush(void);

void handle_page_fault(uint64 epc, uint64 cause, uint64 tval);
void *alloc_page(void);
void free_page(void *pa);

#endif
