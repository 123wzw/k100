.section .text.boot
.global _start
_start:
    csrr    t0, mhartid
    bnez    t0, halt

    la      sp, stack_top
    j       kernel_main

halt:
    wfi
    j       halt

.section .bss
.align 16
stack_bottom:
.skip 65536
stack_top:
