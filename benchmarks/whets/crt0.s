# 0 "../benchmarks/whets/crt0.S"
# 0 "<built-in>"
# 0 "<command-line>"
# 1 "../benchmarks/whets/crt0.S"
.section .init
.global _start

_start:
    # 1. Initialize Stack Pointer (Top of RAM)
    la sp, _stack_top

    # 2. Initialize Global Pointer (Used for sdata access)
    .option push
    .option norelax
    la gp, __global_pointer$
    .option pop

    # 3. Copy .data from ROM to RAM
    la a0, _data_load # Load address (in ROM)
    la a1, _data_start # Destination start (in RAM)
    la a2, _data_end # Destination end
    bge a1, a2, skip_data_copy
copy_data_loop:
    lw t0, 0(a0)
    sw t0, 0(a1)
    addi a0, a0, 4
    addi a1, a1, 4
    blt a1, a2, copy_data_loop
skip_data_copy:

    # 4. Clear .bss section (Zero out uninitialized variables)
    la a0, _bss_start
    la a1, _bss_end
    bge a0, a1, skip_bss_clear
clear_bss_loop:
    sw x0, 0(a0)
    addi a0, a0, 4
    blt a0, a1, clear_bss_loop
skip_bss_clear:

    # 5. Call main
    jal main

    # 6. Infinite loop if main returns
_exit_loop:
    j _exit_loop
