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
.L23:
	j	.L23
	.size	_exit, .-_exit
	.section	.sdata,"aw"
	.align	2
	.type	heap_ptr, @object
	.size	heap_ptr, 4
heap_ptr:
	.word	_end
	.globl	__trunctfdf2
	.ident	"GCC: (g5115c7e447f) 15.2.0"
	.section	.note.GNU-stack,"",@progbits
