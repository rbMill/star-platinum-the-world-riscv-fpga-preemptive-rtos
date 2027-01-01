# Program for tb_core_fixes.sv. Each check stores one value, and the testbench compares it.
# A store to INTR sets the interrupt inputs: bit 0 software, bit 1 timer, bit 2 UART.
    .equ RAM,   0x02000000
    .equ OUT,   0x02001000
    .equ DONE,  0x02003ffc
    .equ INTR,  0xf8000000

    .macro check n, reg
    sw    \reg, (4 * \n)(s0)
    .endm
    .macro clear_trap               # s2 = last cause, s3 = last mtval, s4 = number of traps
    li    s2, -1
    li    s3, -1
    li    s4, 0
    .endm

    .section .text
    .globl _start
_start:
    la    t0, handler
    csrw  mtvec, t0
    li    s0, OUT
    li    s1, RAM
    li    s5, INTR
    li    t0, 0x6000                # FS on
    csrs  mstatus, t0
    clear_trap

    # 0-1: floating-point flags add up and stay
    csrwi fflags, 0
    li    t0, 1
    li    t1, 3
    fcvt.d.w fa0, t0
    fcvt.d.w fa1, t1
    fdiv.d fa2, fa0, fa1            # 1/3 is inexact: flag NX = 1
    fadd.d fa3, fa0, fa0            # 1+1 is exact and must not clear NX
    csrr  t2, fflags
    check 0, t2
    csrwi fflags, 0
    csrr  t2, fflags
    check 1, t2

    # 2-8: atomic instructions
    li    t0, 100
    sw    t0, 0(s1)
    li    t1, 5
    amoadd.w t2, t1, (s1)
    addi  t2, t2, 1                 # uses the result at once
    check 2, t2                     # 100 + 1
    lw    t2, 0(s1)
    check 3, t2                     # 105
    li    t1, 7
    amoswap.w t2, t1, (s1)
    check 4, t2                     # 105
    lr.w  t2, (s1)
    check 5, t2                     # 7
    li    t1, 9
    sc.w  t2, t1, (s1)
    addi  t2, t2, 16
    check 6, t2                     # 0 + 16: success
    sc.w  t2, t1, (s1)
    addi  t2, t2, 16
    check 7, t2                     # 1 + 16: no lock any more
    lw    t2, 0(s1)
    check 8, t2                     # 9

    # 9-10: these must not trap
    clear_trap
    fence w, o
    .word 0x0000000f                # fence with nothing selected
    check 9, s4
    wfi
    check 10, s4

    # 11-15: bad addresses are reported, also when the program is in ROM
    clear_trap
    li    t0, 0x50000000
    lw    t1, 0(t0)
    check 11, s2                    # 5
    check 12, s3                    # the address
    clear_trap
    sw    t1, 4(t0)
    check 13, s2                    # 7
    check 14, s3
    li    t0, 0xf8000004
    clear_trap
    lw    t1, 0(t0)
    check 15, s4                    # 0: the timer block is a valid address

    # 16-17: the trap report belongs to the real address, not to an old value
    li    t0, -1
    sw    t0, 8(s1)
    li    t0, 0x02000102
    sw    t0, 12(s1)
    clear_trap
    la    s6, 1f
    lw    t1, 8(s1)
    lw    t1, 12(s1)
    jr    t1                        # misaligned target 0x02000102
1:  check 16, s2                    # 0
    check 17, s3                    # 0x02000102
    li    s6, 0

    # 18-20: floating point while it is off traps, and does not freeze
    li    t0, 0x6000
    csrc  mstatus, t0
    clear_trap
    fadd.d fa3, fa0, fa0
    check 18, s2                    # 2
    clear_trap
    fsd   fa0, 16(s1)
    check 19, s2                    # 2
    clear_trap
    csrr  t2, fcsr
    check 20, s2                    # 2
    li    t0, 0x6000
    csrs  mstatus, t0

    # 21-24: CSR rules
    clear_trap
    csrr  t2, 0x5c0                 # does not exist
    check 21, s2                    # 2
    clear_trap
    csrw  mhartid, zero             # read-only
    check 22, s2                    # 2
    clear_trap
    csrr  t2, mhartid               # reading is fine
    check 23, s4                    # 0
    csrr  t2, misa
    check 24, t2                    # RV32 with A, D, F, I, M

    # 25-26: mret restores MIE from MPIE and then sets MPIE
    li    t0, 0x1888
    csrc  mstatus, t0
    li    t0, 0x1800
    csrs  mstatus, t0               # MPP = machine, MPIE = 0, MIE = 0
    la    t0, 2f
    csrw  mepc, t0
    mret
2:  csrr  t2, mstatus
    andi  t2, t2, 0x88
    check 25, t2                    # 0x80
    li    t0, 0x1800
    csrc  mstatus, t0
    li    t0, 0x0800
    csrs  mstatus, t0               # MPP = supervisor does not exist
    csrr  t2, mstatus
    li    t0, 0x1800
    and   t2, t2, t0
    check 26, t2                    # 0: the bad value is ignored

    # 27-29: user mode and back
    clear_trap
    li    t0, 0x1800
    csrc  mstatus, t0
    la    t0, 3f
    csrw  mepc, t0
    mret
3:  csrr  t2, mscratch              # not allowed in user mode; the handler returns to machine mode
    check 27, s2                    # 2
    csrw  mscratch, s0              # works again: we are in machine mode
    csrr  t2, mscratch
    check 28, t2
    clear_trap
    li    t0, 0x1800
    csrc  mstatus, t0
    la    t0, 4f
    csrw  mepc, t0
    mret
4:  ecall
    check 29, s2                    # 8: call from user mode

    # 30-33: each interrupt source on the full core, then vectored mode
    li    t0, 0x10088
    csrw  mie, t0
    csrsi mstatus, 8
    clear_trap
    li    t0, 1
    sw    t0, 0(s5)
    call  wait
    check 30, s2                    # 0x80000003
    clear_trap
    li    t0, 2
    sw    t0, 0(s5)
    call  wait
    check 31, s2                    # 0x80000007
    clear_trap
    li    t0, 4
    sw    t0, 0(s5)
    call  wait
    check 32, s2                    # 0x80000010
    la    t0, vectors
    addi  t0, t0, 1
    csrw  mtvec, t0
    li    s7, 0
    li    t0, 2
    sw    t0, 0(s5)
    call  wait
    check 33, s7                    # 7: entered through entry 7
    la    t0, handler
    csrw  mtvec, t0

    # 34: an interrupt that stops mret itself must save the address of mret.
    # A kernel must keep interrupts off here, because the interrupt overwrites mepc.
    clear_trap
    la    s6, 6f
    csrci mstatus, 8
    li    t0, 0x1880
    csrs  mstatus, t0
    li    t0, 2
    sw    t0, 0(s5)
    lw    t1, 4(s5)
    csrsi mstatus, 8
5:  mret
6:  la    t0, 5b
    sub   s8, s8, t0
    check 34, s8                    # 0

    li    t0, DONE
    li    t1, 1
    sw    t1, 0(t0)
end:
    j     end

wait:
    li    t3, 40
7:  addi  t3, t3, -1
    bnez  t3, 7b
    ret

    # Saves the cause and mtval. Skips the instruction after an exception.
    # Always returns to machine mode. If s6 is not 0, it returns there instead.
    .balign 4
handler:
    csrr  s2, mcause
    csrr  s3, mtval
    addi  s4, s4, 1
    bltz  s2, 8f
    csrr  s9, mepc
    addi  s9, s9, 4
    beqz  s6, 9f
    mv    s9, s6
9:  csrw  mepc, s9
    li    s9, 0x1800
    csrs  mstatus, s9
    mret
handler_clear:
8:  sw    zero, 0(s5)               # clear the interrupt
    lw    s9, 4(s5)
    csrr  s8, mepc
    beqz  s6, 10f
    csrw  mepc, s6
10: mret

    .balign 256
vectors:
    .rept 7
    j     bad_entry
    .endr
    j     entry7
    .rept 24
    j     bad_entry
    .endr
bad_entry:
    li    s7, 99
    j     handler_clear
entry7:
    li    s7, 7
    j     handler_clear
