
/tmp/bench/v41/gather/gcc.elf:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000780 <main>:
 780:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 784:	90000100 	adrp	x0, 20000 <exit@GLIBC_2.17>
 788:	90000001 	adrp	x1, 0 <__abi_tag-0x278>
 78c:	910003fd 	mov	x29, sp
 790:	b9405000 	ldr	w0, [x0, #80]
 794:	90000003 	adrp	x3, 0 <__abi_tag-0x278>
 798:	3dc2dc21 	ldr	q1, [x1, #2928]
 79c:	b000010a 	adrp	x10, 21000 <table+0xf90>
 7a0:	4f000484 	movi	v4.4s, #0x4
 7a4:	9101c141 	add	x1, x10, #0x70
 7a8:	3dc2e063 	ldr	q3, [x3, #2944]
 7ac:	4e040c02 	dup	v2.4s, w0
 7b0:	91400822 	add	x2, x1, #0x2, lsl #12
 7b4:	d503201f 	nop
 7b8:	4ea11c20 	mov	v0.16b, v1.16b
 7bc:	4ea48421 	add	v1.4s, v1.4s, v4.4s
 7c0:	4ea28400 	add	v0.4s, v0.4s, v2.4s
 7c4:	4ea39c00 	mul	v0.4s, v0.4s, v3.4s
 7c8:	3c810420 	str	q0, [x1], #16
 7cc:	eb01005f 	cmp	x2, x1
 7d0:	54ffff41 	b.ne	7b8 <main+0x38>  // b.any
 7d4:	52823ae2 	mov	w2, #0x11d7                	// #4567
 7d8:	90000003 	adrp	x3, 0 <__abi_tag-0x278>
 7dc:	4f000483 	movi	v3.4s, #0x4
 7e0:	90000101 	adrp	x1, 20000 <exit@GLIBC_2.17>
 7e4:	1b027c02 	mul	w2, w0, w2
 7e8:	9101c021 	add	x1, x1, #0x70
 7ec:	3dc2dc61 	ldr	q1, [x3, #2928]
 7f0:	91400423 	add	x3, x1, #0x1, lsl #12
 7f4:	4e040c42 	dup	v2.4s, w2
 7f8:	4ea11c20 	mov	v0.16b, v1.16b
 7fc:	4ea38421 	add	v1.4s, v1.4s, v3.4s
 800:	4ea09c00 	mul	v0.4s, v0.4s, v0.4s
 804:	6e221c00 	eor	v0.16b, v0.16b, v2.16b
 808:	3c810420 	str	q0, [x1], #16
 80c:	eb01007f 	cmp	x3, x1
 810:	54ffff41 	b.ne	7f8 <main+0x78>  // b.any
 814:	9101c14a 	add	x10, x10, #0x70
 818:	52900009 	mov	w9, #0x8000                	// #32768
 81c:	d503201f 	nop
 820:	d37e2402 	ubfiz	x2, x0, #2, #10
 824:	0b001401 	add	w1, w0, w0, lsl #5
 828:	8b020140 	add	x0, x10, x2
 82c:	9400005d 	bl	9a0 <window>
 830:	71000529 	subs	w9, w9, #0x1
 834:	54ffff61 	b.ne	820 <main+0xa0>  // b.any
 838:	2a0003e2 	mov	w2, w0
 83c:	90000001 	adrp	x1, 0 <__abi_tag-0x278>
 840:	52800040 	mov	w0, #0x2                   	// #2
 844:	912da021 	add	x1, x1, #0xb68
 848:	97ffffb6 	bl	720 <__printf_chk@plt>
 84c:	52800000 	mov	w0, #0x0                   	// #0
 850:	a8c17bfd 	ldp	x29, x30, [sp], #16
 854:	d65f03c0 	ret

Disassembly of section .fini:
