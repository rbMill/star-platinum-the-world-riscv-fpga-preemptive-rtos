OUTPUT_ARCH( "riscv" )
ENTRY(_start)

MEMORY
{
    ROM (rx)  : ORIGIN = 0x00000000, LENGTH = 256K
    RAM (rwx) : ORIGIN = 0xC0000000, LENGTH = 64M
}

SECTIONS
{
    .text : {
        *(.text.init)
        *(.text*)
        _stext = .;
        _etext = .;
    } > ROM

    .rodata : { *(.rodata*) } > ROM

    .data : ALIGN(8) {
        _data_vma = .;
        *(.data*)
        PROVIDE(__global_pointer$ = . + 0x800);
        _data_vma_end = .;
    } > RAM AT > ROM

    _data_lma = LOADADDR(.data);

    .bss : ALIGN(8) {
        PROVIDE(_bss_start = .);
        *(.bss*)
        *(COMMON)
        _bss_end = .;
    } > RAM

    _end = .;
    PROVIDE(end = .);

    _stack_ptr = ORIGIN(RAM) + LENGTH(RAM); /* End of 64MB RAM */

}