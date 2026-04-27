OUTPUT_ARCH( "riscv" )
ENTRY(_start)

/* Memory regions as defined in your setup [cite: 1] */
MEMORY
{
    ROM (rx)  : ORIGIN = 0x00000000, LENGTH = 256K
    RAM (rwx) : ORIGIN = 0xC0000000, LENGTH = 64M
    UART (rw) : ORIGIN = 0xF0000000, LENGTH = 8
}

/* Symbols for stack initialization [cite: 1] */
_stack_top = ORIGIN(RAM) + LENGTH(RAM);

SECTIONS
{
    /* 1. Code and ALL read-only data stay in ROM  */
    .text :
    {
        . = ALIGN(4);
        KEEP(*(.init))
        *(.text*)
        *(.rodata*)
        *(.srodata*) /* Catch the small-read-only data that caused overlaps */
        KEEP(*(.fini))
        . = ALIGN(4);
    } > ROM

    /* Define where the data LMA starts in ROM immediately after .text [cite: 4] */
    _data_load = LOADADDR(.text) + SIZEOF(.text);

    /* 2. Initialized data (VMA in RAM, LMA in ROM) [cite: 4-6] */
    .data : AT(_data_load)
    {
        . = ALIGN(4);
        _data_start = .;
        *(.data*)
        . = ALIGN(4);
        _data_end = .;
    } > RAM

    /* 3. Small data section (VMA in RAM, LMA following .data in ROM) [cite: 7, 8] */
    .sdata : AT(LOADADDR(.data) + SIZEOF(.data))
    {
        . = ALIGN(4);
        _sdata_start = .;
        *(.sdata*)
        . = ALIGN(4);
        _sdata_end = .;
    } > RAM

    /* Global pointer setup (middle of small data region) [cite: 9] */
    __global_pointer$ = _sdata_start + 0x800;

    /* 4. Uninitialized data (BSS) - only in RAM [cite: 9-11] */
    .bss :
    {
        . = ALIGN(4);
        _bss_start = .;
        *(.sbss*)
        *(.bss*)
        *(COMMON)
        . = ALIGN(4);
        _bss_end = .;
    } > RAM

    /* 5. Heap management symbols for _sbrk  */
    . = ALIGN(8);
    _end = .;
    _heap_start = .; 
    PROVIDE(end = .);

    /* 6. UART mapped region (symbol exposure only) [cite: 13, 14] */
    .uart (NOLOAD) :
    {
        _uart_base = ORIGIN(UART);
    } > UART
}