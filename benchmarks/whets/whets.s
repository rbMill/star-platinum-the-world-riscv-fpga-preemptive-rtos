	.file	"whets.c"
	.option nopic
	.attribute arch, "rv32i2p1_m2p0_a2p1_f2p2_d2p2_zicntr2p0_zicsr2p0_zifencei2p0_zmmul1p0_zaamo1p0_zalrsc1p0"
	.attribute unaligned_access, 0
	.attribute stack_align, 16
	.text
	.align	2
	.globl	PA
	.type	PA, @function
PA:
	fld	ft0,T,a5
	fld	ft1,T2,a5
	fld	fa4,8(a0)
	fld	fa5,16(a0)
	fld	fa1,24(a0)
	fld	fa3,32(a0)
	li	a5,6
.L2:
	fadd.d	fa4,fa4,fa5
	addi	a5,a5,-1
	fadd.d	fa4,fa4,fa1
	fsub.d	fa4,fa4,fa3
	fmul.d	fa4,fa4,ft0
	fadd.d	fa5,fa4,fa5
	fsub.d	fa5,fa5,fa1
	fadd.d	fa5,fa5,fa3
	fmul.d	fa5,fa5,ft0
	fsub.d	fa2,fa4,fa5
	fsub.d	fa0,fa5,fa4
	fadd.d	fa2,fa2,fa1
	fadd.d	fa2,fa2,fa3
	fmul.d	fa1,fa2,ft0
	fadd.d	fa2,fa0,fa1
	fadd.d	fa3,fa2,fa3
	fdiv.d	fa3,fa3,ft1
	bne	a5,zero,.L2
	li	a5,6
	fsd	fa4,8(a0)
	fsd	fa5,16(a0)
	fsd	fa1,24(a0)
	fsd	fa3,32(a0)
	sw	a5,J,a4
	ret
	.size	PA, .-PA
	.align	2
	.globl	P0
	.type	P0, @function
P0:
	lw	a3,K
	lla	a5,.LANCHOR0
	lw	a4,J
	slli	a3,a3,3
	add	a3,a5,a3
	lw	a2,L
	fld	fa5,0(a3)
	slli	a4,a4,3
	add	a4,a5,a4
	slli	a2,a2,3
	fsd	fa5,0(a4)
	add	a5,a5,a2
	fld	fa5,0(a5)
	fsd	fa5,0(a3)
	fld	fa5,0(a4)
	fsd	fa5,0(a5)
	ret
	.size	P0, .-P0
	.align	2
	.globl	P3
	.type	P3, @function
P3:
	fadd.d	fa0,fa0,fa1
	fld	fa5,T,a5
	fld	fa4,T2,a5
	fmadd.d	fa1,fa0,fa5,fa1
	fmul.d	fa1,fa1,fa5
	fmadd.d	fa0,fa0,fa5,fa1
	fdiv.d	fa0,fa0,fa4
	fsd	fa0,0(a0)
	ret
	.size	P3, .-P3
	.section	.rodata.str1.4,"aMS",@progbits,1
	.align	2
.LC0:
	.string	"Cycle: "
	.align	2
.LC1:
	.string	"\nInstRet: "
	.align	2
.LC2:
	.string	"\nCPI: "
	.align	2
.LC3:
	.string	"\n"
	.text
	.align	2
	.globl	printCPI
	.type	printCPI, @function
printCPI:
	addi	sp,sp,-64
	sw	ra,60(sp)
	sw	s0,56(sp)
	sw	s1,52(sp)
	sw	s2,48(sp)
	mv	s1,a3
	sw	s3,44(sp)
	fsd	fs0,24(sp)
	mv	s0,a2
	mv	s2,a0
	mv	s3,a1
	call	__floatdisf
	fmv.s	fs0,fa0
	mv	a1,s1
	mv	a0,s0
	call	__floatdisf
	fdiv.s	fa0,fs0,fa0
	lla	a0,.LC0
	fsw	fa0,12(sp)
	call	send_string
	mv	a1,s3
	lla	a2,.LANCHOR0+40
	mv	a0,s2
	call	long_long_to_str
	lla	a0,.LANCHOR0+40
	call	send_string
	lla	a0,.LC1
	call	send_string
	mv	a1,s1
	lla	a2,.LANCHOR0+40
	mv	a0,s0
	call	long_long_to_str
	lla	a0,.LANCHOR0+40
	call	send_string
	lla	a0,.LC2
	call	send_string
	flw	fa0,12(sp)
	li	a1,2
	lla	a0,.LANCHOR0+40
	call	float_to_str
	lla	a0,.LANCHOR0+40
	call	send_string
	lw	s0,56(sp)
	lw	ra,60(sp)
	lw	s1,52(sp)
	lw	s2,48(sp)
	lw	s3,44(sp)
	fld	fs0,24(sp)
	lla	a0,.LC3
	addi	sp,sp,64
	tail	send_string
	.size	printCPI, .-printCPI
	.section	.rodata.str1.4
	.align	2
.LC8:
	.string	"WHETSTONE BENCHMARK STARTING\n\n"
	.align	2
.LC14:
	.string	"Insufficient duration- Increase the LOOP count\n"
	.align	2
.LC15:
	.string	"Loops: "
	.align	2
.LC16:
	.string	"\nIterations: "
	.align	2
.LC17:
	.string	"\nDuration: "
	.align	2
.LC18:
	.string	" sec\n"
	.align	2
.LC22:
	.string	"C Converted Double Precision Whetstones: "
	.align	2
.LC23:
	.string	" MIPS \n"
	.align	2
.LC24:
	.string	" KIPS \n"
	.align	2
.LC25:
	.string	"\n\n END OF WHETSTONE BENCHMARK"
	.section	.text.startup,"ax",@progbits
	.align	2
	.globl	main
	.type	main, @function
main:
	addi	sp,sp,-112
	lla	a0,.LC8
	sw	ra,108(sp)
	sw	s0,104(sp)
	sw	s1,100(sp)
	sw	s2,96(sp)
	sw	s3,92(sp)
	sw	s4,88(sp)
	sw	s5,84(sp)
	sw	s6,80(sp)
	sw	s7,76(sp)
	fsd	fs0,56(sp)
	fsd	fs1,48(sp)
	fsd	fs2,40(sp)
	fsd	fs3,32(sp)
	fsd	fs4,24(sp)
	fsd	fs5,16(sp)
	call	send_string
.L10:
 #APP
# 11 "functions.h" 1
	rdcycleh s1
# 0 "" 2
# 18 "functions.h" 1
	rdcycle s2
# 0 "" 2
# 11 "functions.h" 1
	rdcycleh a5
# 0 "" 2
 #NO_APP
	bne	s1,a5,.L10
 #APP
# 36 "functions.h" 1
	rdinstret s3
# 0 "" 2
# 37 "functions.h" 1
	rdinstreth s4
# 0 "" 2
 #NO_APP
	fld	fa3,.LC4,a5
	fld	fs2,.LC5,a5
	fld	fa0,.LC9,a5
	fld	fa2,.LC10,a5
	fld	fs3,.LC11,a5
	fmv.d	fa1,fa3
	fmv.d	fa5,fa3
	fmv.d	fa4,fs2
	lla	a2,T
	lla	a3,T1
	lla	a4,T2
	li	a5,12288
	fsd	fa0,0(a2)
	fsd	fa2,0(a3)
	fsd	fs3,0(a4)
	addi	a5,a5,-288
.L11:
	fadd.d	fa4,fa5,fa4
	addi	a5,a5,-1
	fadd.d	fa4,fa4,fa1
	fsub.d	fa4,fa4,fa3
	fmul.d	fa4,fa4,fa0
	fadd.d	fa5,fa4,fa5
	fsub.d	fa5,fa5,fa1
	fadd.d	fa5,fa5,fa3
	fmul.d	fa5,fa5,fa0
	fsub.d	fa2,fa4,fa5
	fsub.d	ft0,fa5,fa4
	fadd.d	fa2,fa2,fa1
	fadd.d	fa2,fa2,fa3
	fmul.d	fa1,fa2,fa0
	fadd.d	fa2,ft0,fa1
	fadd.d	fa3,fa2,fa3
	fmul.d	fa3,fa3,fa0
	bne	a5,zero,.L11
	lla	s5,.LANCHOR0
	li	s0,12288
	fsd	fa4,8(s5)
	fsd	fa5,16(s5)
	fsd	fa1,24(s5)
	fsd	fa3,32(s5)
	addi	s0,s0,1712
.L12:
	lla	a0,.LANCHOR0
	addi	s0,s0,-1
	call	PA
	bne	s0,zero,.L12
	fld	fs0,.LC6,a5
	fld	fa5,.LC12,a5
	li	a3,1
	fmv.d	fs1,fs0
	li	a4,2
	li	a5,3
	li	s0,32768
	sw	a3,J,a2
	fsd	fa5,16(s5)
	sw	a4,K,a3
	fsd	fa5,8(s5)
	sw	a5,L,a4
	addi	s0,s0,-768
.L13:
	fmv.d	fa0,fs1
	addi	s0,s0,-1
	call	sin
	fld	fa5,T2,a5
	fmv.d	fs5,fa0
	fmv.d	fa0,fs1
	fmul.d	fs5,fs5,fa5
	call	cos
	fmv.d	fa5,fa0
	fadd.d	fa0,fs1,fs0
	fmul.d	fs5,fs5,fa5
	call	cos
	fmv.d	fs4,fa0
	fsub.d	fa0,fs1,fs0
	call	cos
	fadd.d	fa0,fs4,fa0
	fsub.d	fa0,fa0,fs2
	fdiv.d	fa0,fs5,fa0
	call	atan
	fld	fa5,T,a5
	fmv.d	fs1,fa0
	fmv.d	fa0,fs0
	fmul.d	fs1,fs1,fa5
	call	sin
	fld	fa5,T2,a5
	fmv.d	fs5,fa0
	fmv.d	fa0,fs0
	fmul.d	fs5,fs5,fa5
	call	cos
	fmv.d	fa5,fa0
	fadd.d	fa0,fs1,fs0
	fmul.d	fs5,fs5,fa5
	call	cos
	fmv.d	fs4,fa0
	fsub.d	fa0,fs1,fs0
	call	cos
	fadd.d	fa0,fs4,fa0
	fsub.d	fa0,fa0,fs2
	fdiv.d	fa0,fs5,fa0
	call	atan
	fld	fa5,T,a5
	fmul.d	fs0,fa0,fa5
	bne	s0,zero,.L13
	fld	fa5,.LC13,a5
	li	a3,1
	li	a4,2
	li	a5,3
	li	s0,614400
	sw	a3,J,a2
	fsd	fs2,8(s5)
	sw	a4,K,a3
	fsd	fs3,16(s5)
	fsd	fa5,24(s5)
	sw	a5,L,a4
	addi	s0,s0,1600
.L14:
	addi	s0,s0,-1
	call	P0
	bne	s0,zero,.L14
	fld	fa0,.LC7,a5
	li	a4,2
	li	a5,3
	li	s0,94208
	sw	a4,J,a3
	addi	s0,s0,-1208
	sw	a5,K,a4
.L15:
	call	log
	fld	fa5,T1,a5
	addi	s0,s0,-1
	fdiv.d	fa0,fa0,fa5
	call	exp
	call	sqrt
	bne	s0,zero,.L15
.L16:
 #APP
# 11 "functions.h" 1
	rdcycleh s0
# 0 "" 2
# 18 "functions.h" 1
	rdcycle s5
# 0 "" 2
# 11 "functions.h" 1
	rdcycleh a5
# 0 "" 2
 #NO_APP
	bne	s0,a5,.L16
 #APP
# 36 "functions.h" 1
	rdinstret s7
# 0 "" 2
# 37 "functions.h" 1
	rdinstreth s6
# 0 "" 2
 #NO_APP
	lla	a0,.LC3
	call	send_string
	sub	a2,s7,s3
	sgtu	s7,a2,s7
	sub	s6,s6,s4
	sub	a3,s6,s7
	beq	s2,s5,.L32
.L17:
	sub	s2,s5,s2
	sgtu	s5,s2,s5
	sub	s0,s0,s1
	sub	s0,s0,s5
	mv	a1,s0
	mv	a0,s2
	call	printCPI
	lla	a0,.LC15
	call	send_string
	lla	a2,.LANCHOR0+40
	li	a1,0
	li	a0,1000
	call	long_long_to_str
	lla	a0,.LANCHOR0+40
	call	send_string
	lla	a0,.LC16
	call	send_string
	lla	a2,.LANCHOR0+40
	li	a1,0
	li	a0,1
	call	long_long_to_str
	lla	a0,.LANCHOR0+40
	call	send_string
	lla	a0,.LC17
	call	send_string
	mv	a1,s0
	lla	a2,.LANCHOR0+40
	mv	a0,s2
	call	long_long_to_str
	lla	a0,.LANCHOR0+40
	call	send_string
	lla	a0,.LC18
	call	send_string
	mv	a0,s2
	mv	a1,s0
	call	__floatundisf
	fld	fa4,.LC19,a5
	fcvt.d.s	fa5,fa0
	flw	fs0,.LC20,a5
	flw	fs1,.LC21,a5
	fmul.d	fa5,fa5,fa4
	lla	a0,.LC22
	fcvt.s.d	fa5,fa5
	fdiv.s	fs0,fs0,fa5
	fge.s	a5,fs0,fs1
	bne	a5,zero,.L33
	call	send_string
	fmv.s	fa0,fs0
	li	a1,2
	lla	a0,.LANCHOR0+40
	call	float_to_str
	lla	a0,.LANCHOR0+40
	call	send_string
	lla	a0,.LC24
	call	send_string
	lla	a0,.LANCHOR0+40
	call	send_string
.L21:
	lla	a0,.LC25
	call	send_string
	li	a0,0
.L9:
	lw	ra,108(sp)
	lw	s0,104(sp)
	lw	s1,100(sp)
	lw	s2,96(sp)
	lw	s3,92(sp)
	lw	s4,88(sp)
	lw	s5,84(sp)
	lw	s6,80(sp)
	lw	s7,76(sp)
	fld	fs0,56(sp)
	fld	fs1,48(sp)
	fld	fs2,40(sp)
	fld	fs3,32(sp)
	fld	fs4,24(sp)
	fld	fs5,16(sp)
	addi	sp,sp,112
	jr	ra
.L33:
	call	send_string
	fdiv.s	fa0,fs0,fs1
	li	a1,2
	lla	a0,.LANCHOR0+40
	call	float_to_str
	lla	a0,.LANCHOR0+40
	call	send_string
	lla	a0,.LC23
	call	send_string
	j	.L21
.L32:
	bne	s1,s0,.L17
	lla	a0,.LC14
	sw	a2,12(sp)
	sw	a3,8(sp)
	call	send_string
	lw	a2,12(sp)
	lw	a3,8(sp)
	li	a0,0
	li	a1,0
	call	printCPI
	li	a0,1
	j	.L9
	.size	main, .-main
	.globl	string_buf
	.globl	L
	.globl	K
	.globl	J
	.globl	E1
	.globl	T2
	.globl	T1
	.globl	T
	.section	.srodata.cst8,"aM",@progbits,8
	.align	3
.LC4:
	.word	0
	.word	-1074790400
	.align	3
.LC5:
	.word	0
	.word	1072693248
	.align	3
.LC6:
	.word	0
	.word	1071644672
	.align	3
.LC7:
	.word	0
	.word	1072168960
	.align	3
.LC9:
	.word	611603343
	.word	1071644567
	.align	3
.LC10:
	.word	1236950581
	.word	1071645196
	.align	3
.LC11:
	.word	0
	.word	1073741824
	.align	3
.LC12:
	.word	0
	.word	1075314688
	.align	3
.LC13:
	.word	0
	.word	1074266112
	.align	3
.LC19:
	.word	-500134854
	.word	1045789070
	.section	.srodata.cst4,"aM",@progbits,4
	.align	2
.LC20:
	.word	1203982336
	.align	2
.LC21:
	.word	1148846080
	.bss
	.align	3
	.set	.LANCHOR0,. + 0
	.type	E1, @object
	.size	E1, 40
E1:
	.zero	40
	.type	string_buf, @object
	.size	string_buf, 60
string_buf:
	.zero	60
	.section	.sbss,"aw",@nobits
	.align	3
	.type	L, @object
	.size	L, 4
L:
	.zero	4
	.type	K, @object
	.size	K, 4
K:
	.zero	4
	.type	J, @object
	.size	J, 4
J:
	.zero	4
	.zero	4
	.type	T2, @object
	.size	T2, 8
T2:
	.zero	8
	.type	T1, @object
	.size	T1, 8
T1:
	.zero	8
	.type	T, @object
	.size	T, 8
T:
	.zero	8
	.globl	__floatundisf
	.globl	__floatdisf
	.ident	"GCC: (g5115c7e447f) 15.2.0"
	.section	.note.GNU-stack,"",@progbits
