OUTPUT_ARCH(riscv)
ENTRY(_start)

BASE_ADDRESS = 0x80000000;

SECTIONS
{
    . = BASE_ADDRESS;

    .text ALIGN(4K) : {
        *(.text.boot)
        *(.text)
        *(.text.*)
    }

    .rodata ALIGN(4K) : {
        *(.rodata)
        *(.rodata.*)
    }

    .data ALIGN(4K) : {
        *(.data)
        *(.data.*)
    }

    .bss ALIGN(4K) : {
        __bss_start = .;
        *(.bss)
        *(.bss.*)
        *(COMMON)
        __bss_end = .;
    }

    .heap ALIGN(4K) : {
        __heap_start = .;
        . += 1024K;
        __heap_end = .;
    }

    /DISCARD/ : {
        *(.comment)
        *(.note*)
    }

    _end = .;
}
