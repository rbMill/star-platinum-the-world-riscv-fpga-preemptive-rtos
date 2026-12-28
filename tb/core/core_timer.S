# Program for tb_core_timer.sv. It mixes the instructions a process will use.
# The timer may stop it at any point. The results must stay the same.
    .equ RAM,    0x02000000
    .equ SIG,    0x02001000     # results, compared by the testbench
    .equ LOG,    0x02002000     # written by the handler: count, last mcause, wrong causes
    .equ DONE,   0x02003ffc
    .equ TIMER,  0xf8004000     # any store here clears the timer output

    .section .text
    .globl _start
_start:
    la    t0, handler
    csrw  mtvec, t0
    li    sp, RAM + 0x800
    li    s0, SIG
    li    s1, RAM
    li    t0, LOG
    sw    zero, 0(t0)
    sw    zero, 4(t0)
    sw    zero, 8(t0)
    li    t0, 0x6000            # FS on
    csrs  mstatus, t0
    li    t0, 0x80              # MTIE
    csrw  mie, t0
    li    s2, 0
    li    s3, 0
    li    s4, 3                 # passes, so that the second one runs from the cache
    li    s5, 0x1234
    csrw  mscratch, s5
    li    t0, 7
    fcvt.d.w fs0, t0
    li    t0, 3
    fcvt.d.w fs1, t0
    fcvt.d.w fs2, zero
    csrsi mstatus, 8            # interrupts on

pass:
    # arithmetic and logic: each result needs the one before it
    addi  s2, s2, 1
    slli  s2, s2, 1
    xori  s2, s2, 0x55
    add   s3, s3, s2
    sub   s3, s3, s4

    # stores and loads: a counter in memory must go up exactly once
    sw    s2, 16(s1)
    lw    t0, 16(s1)
    add   s3, s3, t0
    lw    t1, 20(s1)
    addi  t1, t1, 1
    sw    t1, 20(s1)
    sb    s2, 25(s1)
    sh    s3, 26(s1)
    lbu   t2, 25(s1)
    lh    t3, 26(s1)
    add   s3, s3, t2
    add   s3, s3, t3

    # taken and untaken branches, call and return
    beq   zero, s4, 1f
    addi  s3, s3, 5
1:  bne   zero, s4, 2f
    addi  s3, s3, 1000          # must never run
2:  jal   ra, leaf
    jal   ra, frame

    # multiply and divide
    mul   t0, s3, s2
    mulh  t1, s3, t0
    div   t2, t0, s2
    remu  t3, t0, s4
    xor   s3, s3, t0
    add   s3, s3, t1
    add   s3, s3, t2
    add   s3, s3, t3

    # floating point
    fadd.d  fs2, fs2, fs0
    fmul.d  fs3, fs2, fs1
    fdiv.d  fs4, fs3, fs0
    fmadd.d fs2, fs4, fs1, fs2
    fsqrt.d fs5, fs2
    fsd     fs5, 40(s1)
    fld     fs6, 40(s1)
    fadd.d  fs2, fs2, fs6

    # CSR swap: if it runs twice, the old value is lost
    csrrw s5, mscratch, s2
    add   s3, s3, s5
    csrrw t0, fflags, zero
    csrrci t1, mstatus, 8       # short critical section, as a kernel would use
    addi  s3, s3, 3
    csrsi mstatus, 8

    addi  s4, s4, -1
    bnez  s4, pass

    csrci mstatus, 8
    csrr  t0, mscratch
    lw    t1, 20(s1)
    sw    s2, 0(s0)
    sw    s3, 4(s0)
    sw    t0, 8(s0)
    sw    t1, 12(s0)
    fsd   fs2, 16(s0)
    fsd   fs4, 24(s0)
    sw    s5, 32(s0)
    sw    sp, 36(s0)
    li    t0, DONE
    li    t1, 1
    sw    t1, 0(t0)
end:
    j     end

leaf:
    addi  s3, s3, 7
    ret

frame:                          # return address loaded right before the return
    addi  s6, s1, 0x400
    sw    ra, 12(s6)
    li    t0, -1
    sw    t0, 8(s6)
    lw    t0, 8(s6)
    lw    ra, 12(s6)
    jr    ra
    addi  s3, s3, 1000          # must never run

    .balign 4
handler:
    addi  sp, sp, -16
    sw    t0, 0(sp)
    sw    t1, 4(sp)
    sw    t2, 8(sp)
    li    t0, LOG
    lw    t1, 0(t0)
    addi  t1, t1, 1
    sw    t1, 0(t0)
    csrr  t1, mcause
    sw    t1, 4(t0)
    li    t2, 0x80000007
    beq   t1, t2, 3f
    lw    t1, 8(t0)
    addi  t1, t1, 1
    sw    t1, 8(t0)
3:  li    t0, TIMER
    sw    zero, 0(t0)
    lw    t0, 0(t0)             # wait for the store to arrive
    lw    t0, 0(sp)
    lw    t1, 4(sp)
    lw    t2, 8(sp)
    addi  sp, sp, 16
    mret
