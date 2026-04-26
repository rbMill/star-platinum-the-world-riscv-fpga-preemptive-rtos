.section .text.init
.global _start

_start:
    # 1. Initialize Stack Pointer (Top of 64MB RAM)
    la sp, _stack_ptr

    /* Initialize global pointer */
    .option push
    .option norelax
    la      gp, __global_pointer$
    .option pop

    # 2. Enable FPU (Set mstatus.FS bits 14:13 to 11)
    # Required for hardware fdiv.d/fadd.d instructions
    li t0, 0x6000
    csrs mstatus, t0

    # 3. Copy .data from ROM to RAM
    la t0, _data_vma      # RAM destination
    la t1, _data_vma_end  # RAM end
    la t2, _data_lma      # ROM source
    
copy_loop:
    beq t0, t1, clear_bss
    lw t3, 0(t2)
    sw t3, 0(t0)
    addi t0, t0, 4
    addi t2, t2, 4
    j copy_loop

clear_bss:
    la t0, _bss_start
    la t1, _bss_end

zero_loop:
    beq t0, t1, launch
    sw x0, 0(t0)
    addi t0, t0, 4
    j zero_loop

launch:
    call main
    sb x0, -1(x0)
