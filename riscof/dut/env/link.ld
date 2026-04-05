OUTPUT_ARCH( "riscv" )
ENTRY(rvtest_entry_point)


MEMORY
{
    ROM (rx)    : ORIGIN = 0x00000000, LENGTH = 16M
    RAM (rwx)   : ORIGIN = 0x02000000, LENGTH = 1M
}

SECTIONS
{

    .text : {
        *(.text)
    } > ROM

    .data : {
        *(.data)
    } > RAM

    .data.string : {
        *(.data.string)
    } > RAM

    .bss : {
        *(.bss)
    } > RAM

}