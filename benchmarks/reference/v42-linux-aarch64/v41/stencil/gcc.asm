
/tmp/bench/v41/stencil/gcc.elf:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000780 <main>:
 780:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 784:	90000100 	adrp	x0, 20000 <exit@GLIBC_2.17>
 788:	90000004 	adrp	x4, 0 <__abi_tag-0x278>
 78c:	910003fd 	mov	x29, sp
 790:	b9405002 	ldr	w2, [x0, #80]
 794:	90000001 	adrp	x1, 0 <__abi_tag-0x278>
 798:	3dc2bc87 	ldr	q7, [x4, #2800]
 79c:	90000004 	adrp	x4, 0 <__abi_tag-0x278>
 7a0:	4f000496 	movi	v22.4s, #0x4
 7a4:	b000010b 	adrp	x11, 21000 <b+0xf90>
 7a8:	4f0104b5 	movi	v21.4s, #0x25
 7ac:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 7b0:	4e040c46 	dup	v6.4s, w2
 7b4:	9101c163 	add	x3, x11, #0x70
 7b8:	4f070774 	movi	v20.4s, #0xfb
 7bc:	d2800000 	mov	x0, #0x0                   	// #0
 7c0:	4f0107b3 	movi	v19.4s, #0x3d
 7c4:	3dc2c085 	ldr	q5, [x4, #2816]
 7c8:	4f070632 	movi	v18.4s, #0xf1
 7cc:	3dc2b824 	ldr	q4, [x1, #2784]
 7d0:	9101c101 	add	x1, x8, #0x70
 7d4:	4ea41c82 	mov	v2.16b, v4.16b
 7d8:	4ea61cc1 	mov	v1.16b, v6.16b
 7dc:	4ea61cc0 	mov	v0.16b, v6.16b
 7e0:	4eb68484 	add	v4.4s, v4.4s, v22.4s
 7e4:	4eb59441 	mla	v1.4s, v2.4s, v21.4s
 7e8:	4eb39440 	mla	v0.4s, v2.4s, v19.4s
 7ec:	2ea7c023 	umull	v3.2d, v1.2s, v7.2s
 7f0:	6ea7c031 	umull2	v17.2d, v1.4s, v7.4s
 7f4:	2ea5c002 	umull	v2.2d, v0.2s, v5.2s
 7f8:	6ea5c010 	umull2	v16.2d, v0.4s, v5.4s
 7fc:	4e915863 	uzp2	v3.4s, v3.4s, v17.4s
 800:	4e905842 	uzp2	v2.4s, v2.4s, v16.4s
 804:	6f390463 	ushr	v3.4s, v3.4s, #7
 808:	6f3c0442 	ushr	v2.4s, v2.4s, #4
 80c:	6eb49461 	mls	v1.4s, v3.4s, v20.4s
 810:	6eb29440 	mls	v0.4s, v2.4s, v18.4s
 814:	3ca06861 	str	q1, [x3, x0]
 818:	3ca06820 	str	q0, [x1, x0]
 81c:	91004000 	add	x0, x0, #0x10
 820:	f140041f 	cmp	x0, #0x1, lsl #12
 824:	54fffd81 	b.ne	7d4 <main+0x54>  // b.any
 828:	9101c108 	add	x8, x8, #0x70
 82c:	52808004 	mov	w4, #0x400                 	// #1024
 830:	9101c161 	add	x1, x11, #0x70
 834:	2a0203e5 	mov	w5, w2
 838:	91400429 	add	x9, x1, #0x1, lsl #12
 83c:	52800003 	mov	w3, #0x0                   	// #0
 840:	120024a0 	and	w0, w5, #0x3ff
 844:	b840442a 	ldr	w10, [x1], #4
 848:	110ffc06 	add	w6, w0, #0x3ff
 84c:	11000407 	add	w7, w0, #0x1
 850:	924024c6 	and	x6, x6, #0x3ff
 854:	924024e7 	and	x7, x7, #0x3ff
 858:	b8607900 	ldr	w0, [x8, x0, lsl #2]
 85c:	110004a5 	add	w5, w5, #0x1
 860:	b8667906 	ldr	w6, [x8, x6, lsl #2]
 864:	b8677907 	ldr	w7, [x8, x7, lsl #2]
 868:	0b0700c6 	add	w6, w6, w7
 86c:	0b0004c0 	add	w0, w6, w0, lsl #1
 870:	1b0a0c03 	madd	w3, w0, w10, w3
 874:	eb09003f 	cmp	x1, x9
 878:	54fffe41 	b.ne	840 <main+0xc0>  // b.any
 87c:	0b021442 	add	w2, w2, w2, lsl #5
 880:	71000484 	subs	w4, w4, #0x1
 884:	0b020062 	add	w2, w3, w2
 888:	54fffd41 	b.ne	830 <main+0xb0>  // b.any
 88c:	90000001 	adrp	x1, 0 <__abi_tag-0x278>
 890:	52800040 	mov	w0, #0x2                   	// #2
 894:	912b6021 	add	x1, x1, #0xad8
 898:	97ffffa2 	bl	720 <__printf_chk@plt>
 89c:	52800000 	mov	w0, #0x0                   	// #0
 8a0:	a8c17bfd 	ldp	x29, x30, [sp], #16
 8a4:	d65f03c0 	ret

Disassembly of section .fini:
