	.file	"functions.c"
	.option nopic
	.attribute arch, "rv32i2p1_m2p0_a2p1_f2p2_d2p2_zicntr2p0_zicsr2p0_zifencei2p0_zmmul1p0_zaamo1p0_zalrsc1p0"
	.attribute unaligned_access, 0
	.attribute stack_align, 16
	.text
	.align	2
	.globl	send_string
	.type	send_string, @function
send_string:
	li	a4,-268435456
	addi	a4,a4,6
	li	a3,128
.L2:
	lbu	a5,0(a4)
	bne	a5,a3,.L2
	lbu	a5,0(a0)
	beq	a5,zero,.L6
	mv	a4,a0
	li	a3,-268435456
	li	a2,10
	li	a1,13
.L5:
	sb	a5,0(a3)
	addi	a4,a4,1
	bne	a5,a2,.L4
	sb	a1,0(a3)
.L4:
	lbu	a5,0(a4)
	bne	a5,zero,.L5
	sub	a0,a4,a0
	ret
.L6:
	li	a0,0
	ret
	.size	send_string, .-send_string
	.align	2
	.globl	long_long_to_str
	.type	long_long_to_str, @function
long_long_to_str:
	li	a7,-858992640
	li	t4,-858992640
	mv	a3,a0
	mv	t6,a1
	mv	t1,a2
	addi	a7,a7,-819
	addi	t4,t4,-820
	li	a0,9
.L21:
	add	a5,a3,t6
	sltu	a4,a5,a3
	add	a5,a5,a4
	mulhu	a4,a5,a7
	mv	t3,t6
	mv	a6,t1
	addi	t1,t1,1
	mv	t5,a3
	srli	a1,a4,2
	andi	a4,a4,-4
	add	a4,a4,a1
	sub	a5,a5,a4
	sub	a5,a3,a5
	sgtu	a1,a5,a3
	sub	a1,t6,a1
	mul	a1,a1,a7
	mul	t6,a5,t4
	mulhu	a4,a5,a7
	add	a1,a1,t6
	mul	a5,a5,a7
	add	a1,a1,a4
	slli	a4,a1,31
	srli	t6,a1,1
	srli	a5,a5,1
	add	a5,a4,a5
	slli	a4,a5,2
	add	a4,a4,a5
	slli	a4,a4,1
	sub	a4,a3,a4
	addi	a4,a4,48
	sb	a4,-1(t1)
	mv	a3,a5
	bne	t3,zero,.L21
	bgtu	t5,a0,.L21
	sb	zero,0(t1)
	bleu	a6,a2,.L17
	mv	a5,a2
.L18:
	lbu	a3,0(a6)
	lbu	a4,0(a5)
	addi	a6,a6,-1
	sb	a3,0(a5)
	sb	a4,1(a6)
	addi	a5,a5,1
	bltu	a5,a6,.L18
.L17:
	mv	a0,a2
	ret
	.size	long_long_to_str, .-long_long_to_str
	.align	2
	.globl	float_to_str
	.type	float_to_str, @function
float_to_str:
	fmv.s.x	fa5,zero
	addi	sp,sp,-32
	sw	s0,24(sp)
	flt.s	a5,fa0,fa5
	sw	s1,20(sp)
	sw	s2,16(sp)
	fsd	fs0,8(sp)
	sw	ra,28(sp)
	fmv.s	fs0,fa0
	mv	s0,a0
	mv	s1,a1
	mv	s2,a0
	beq	a5,zero,.L23
	fneg.s	fs0,fa0
	li	a5,45
	sb	a5,0(a0)
	addi	s2,a0,1
.L23:
	fmv.s	fa0,fs0
	call	__fixsfdi
	li	a2,-858992640
	li	t1,-858992640
	mv	t5,a0
	mv	t6,a1
	mv	a6,s2
	addi	a2,a2,-819
	addi	t1,t1,-820
	li	t3,9
.L45:
	add	a5,t5,t6
	sltu	a4,a5,t5
	add	a5,a5,a4
	mulhu	a4,a5,a2
	mv	a7,t6
	mv	a3,a6
	addi	a6,a6,1
	mv	t4,t5
	srli	t0,a4,2
	andi	a4,a4,-4
	add	a4,a4,t0
	sub	a5,a5,a4
	sub	a5,t5,a5
	sgtu	a4,a5,t5
	sub	a4,t6,a4
	mul	t0,a5,t1
	mul	a4,a4,a2
	mulhu	t6,a5,a2
	add	a4,a4,t0
	mul	a5,a5,a2
	add	a4,a4,t6
	slli	t0,a4,31
	srli	t6,a4,1
	srli	a5,a5,1
	add	a5,t0,a5
	slli	a4,a5,2
	add	a4,a4,a5
	slli	a4,a4,1
	sub	a4,t5,a4
	addi	a4,a4,48
	sb	a4,-1(a6)
	mv	t5,a5
	bne	a7,zero,.L45
	bgtu	t4,t3,.L45
	sb	zero,0(a6)
	bgeu	s2,a3,.L49
	mv	a5,s2
.L32:
	lbu	a2,0(a3)
	lbu	a4,0(a5)
	addi	a3,a3,-1
	sb	a2,0(a5)
	sb	a4,1(a3)
	addi	a5,a5,1
	bltu	a5,a3,.L32
	lbu	a5,0(s2)
	beq	a5,zero,.L50
.L34:
	addi	s2,s2,1
.L49:
	lbu	a5,0(s2)
	bne	a5,zero,.L34
.L50:
	ble	s1,zero,.L35
	call	__floatdisf
	fsub.s	fa0,fs0,fa0
	flw	fa4,.LC0,a5
	addi	a2,s2,1
	li	a5,46
	addi	a3,s1,1
	sb	a5,0(s2)
	add	a3,s2,a3
	mv	a4,a2
.L36:
	fmul.s	fa0,fa0,fa4
	addi	a4,a4,1
	fcvt.w.s a5,fa0,rtz
	fcvt.s.w	fa5,a5
	addi	a5,a5,48
	sb	a5,-1(a4)
	fsub.s	fa0,fa0,fa5
	bne	a4,a3,.L36
	add	s2,a2,s1
.L35:
	sb	zero,0(s2)
	lw	ra,28(sp)
	mv	a0,s0
	lw	s0,24(sp)
	lw	s1,20(sp)
	lw	s2,16(sp)
	fld	fs0,8(sp)
	addi	sp,sp,32
	jr	ra
	.size	float_to_str, .-float_to_str
	.align	2
	.globl	_sbrk
	.type	_sbrk, @function
_sbrk:
	lw	a5,heap_ptr
	add	a0,a5,a0
	sw	a0,heap_ptr,a4
	mv	a0,a5
	ret
	.size	_sbrk, .-_sbrk
	.align	2
	.globl	__trunctfdf2
	.type	__trunctfdf2, @function
__trunctfdf2:
	lw	a2,0(a0)
	lw	a3,4(a0)
	lw	a4,8(a0)
	lw	a5,12(a0)
	addi	sp,sp,-32
	mv	a0,sp
	sw	ra,28(sp)
	sw	a2,0(sp)
	sw	a3,4(sp)
	sw	a4,8(sp)
	sw	a5,12(sp)
	call	__trunctfdf2
	lw	ra,28(sp)
	addi	sp,sp,32
	jr	ra
	.size	__trunctfdf2, .-__trunctfdf2
	.align	2
	.globl	_write
	.type	_write, @function
_write:
	mv	a0,a2
	ret
	.size	_write, .-_write
	.align	2
	.globl	_close
	.type	_close, @function
_close:
	li	a0,-1
	ret
	.size	_close, .-_close
	.align	2
	.globl	_fstat
	.type	_fstat, @function
_fstat:
	li	a5,8192
	sw	a5,4(a1)
	li	a0,0
	ret
	.size	_fstat, .-_fstat
	.align	2
	.globl	_isatty
	.type	_isatty, @function
_isatty:
	li	a0,1
	ret
	.size	_isatty, .-_isatty
	.align	2
	.globl	_lseek
	.type	_lseek, @function
_lseek:
	li	a0,0
	ret
	.size	_lseek, .-_lseek
	.align	2
	.globl	_read
	.type	_read, @function
_read:
	li	a0,0
	ret
	.size	_read, .-_read
	.align	2
	.globl	_getpid
	.type	_getpid, @function
_getpid:
	li	a0,1
	ret
	.size	_getpid, .-_getpid
	.align	2
	.globl	_kill
	.type	_kill, @function
_kill:
	addi	sp,sp,-16
	sw	ra,12(sp)
	call	__errno
	lw	ra,12(sp)
	li	a5,22
	sw	a5,0(a0)
	li	a0,-1
	addi	sp,sp,16
	jr	ra
	.size	_kill, .-_kill
	.align	2
	.globl	_exit
	.type	_exit, @function
_exit:
.L64:
	j	.L64
	.size	_exit, .-_exit
	.section	.srodata.cst4,"aM",@progbits,4
	.align	2
.LC0:
	.word	1092616192
	.section	.sdata,"aw"
	.align	2
	.type	heap_ptr, @object
	.size	heap_ptr, 4
heap_ptr:
	.word	_end
	.globl	__trunctfdf2
	.globl	__floatdisf
	.globl	__fixsfdi
	.ident	"GCC: (g5115c7e447f) 15.2.0"
	.section	.note.GNU-stack,"",@progbits
