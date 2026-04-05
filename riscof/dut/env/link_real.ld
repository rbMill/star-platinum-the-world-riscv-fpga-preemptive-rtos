OUTPUT_ARCH( "riscv" )
ENTRY(_start)


MEMORY
{
    FLASH (rx) : ORIGIN = 0x00000000, LENGTH = 3072M
    RAM (rwx) : ORIGIN = 0xC0000000, LENGTH = 16K
    UART (rw) : ORIGIN = 0xF0000000, LENGTH = 64M
}

PROVIDE(_stack_top = ORIGIN(RAM) + LENGTH(RAM));

SECTIONS
{

    .text : {
        *(.text.boot)
        *(.text)
    } > FLASH

    .data : {
        *(.data)
    } > RAM

    .bss : {
        *(.bss)
    } > RAM

}