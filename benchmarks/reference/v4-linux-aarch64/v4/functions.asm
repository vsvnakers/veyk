// dot gcc

/tmp/bench/v4/dot/gcc:     file format elf64-littleaarch64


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
 798:	3dc2f887 	ldr	q7, [x4, #3040]
 79c:	90000004 	adrp	x4, 0 <__abi_tag-0x278>
 7a0:	4f000496 	movi	v22.4s, #0x4
 7a4:	b0000108 	adrp	x8, 21000 <b+0xf90>
 7a8:	4f0104b5 	movi	v21.4s, #0x25
 7ac:	90000109 	adrp	x9, 20000 <exit@GLIBC_2.17>
 7b0:	4e040c46 	dup	v6.4s, w2
 7b4:	9101c103 	add	x3, x8, #0x70
 7b8:	4f070774 	movi	v20.4s, #0xfb
 7bc:	d2800000 	mov	x0, #0x0                   	// #0
 7c0:	4f0107b3 	movi	v19.4s, #0x3d
 7c4:	3dc2fc85 	ldr	q5, [x4, #3056]
 7c8:	4f070632 	movi	v18.4s, #0xf1
 7cc:	3dc2f424 	ldr	q4, [x1, #3024]
 7d0:	9101c121 	add	x1, x9, #0x70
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
 828:	9101c129 	add	x9, x9, #0x70
 82c:	52808003 	mov	w3, #0x400                 	// #1024
 830:	9101c100 	add	x0, x8, #0x70
 834:	2a0203e4 	mov	w4, w2
 838:	91400405 	add	x5, x0, #0x1, lsl #12
 83c:	52800001 	mov	w1, #0x0                   	// #0
 840:	92402487 	and	x7, x4, #0x3ff
 844:	b8404406 	ldr	w6, [x0], #4
 848:	11000484 	add	w4, w4, #0x1
 84c:	b8677927 	ldr	w7, [x9, x7, lsl #2]
 850:	1b0604e1 	madd	w1, w7, w6, w1
 854:	eb05001f 	cmp	x0, x5
 858:	54ffff41 	b.ne	840 <main+0xc0>  // b.any
 85c:	0b021442 	add	w2, w2, w2, lsl #5
 860:	71000463 	subs	w3, w3, #0x1
 864:	0b020022 	add	w2, w1, w2
 868:	54fffe41 	b.ne	830 <main+0xb0>  // b.any
 86c:	90000001 	adrp	x1, 0 <__abi_tag-0x278>
 870:	52800040 	mov	w0, #0x2                   	// #2
 874:	912f2021 	add	x1, x1, #0xbc8
 878:	97ffffaa 	bl	720 <__printf_chk@plt>
 87c:	52800000 	mov	w0, #0x0                   	// #0
 880:	a8c17bfd 	ldp	x29, x30, [sp], #16
 884:	d65f03c0 	ret

Disassembly of section .fini:
// dot clang

/tmp/bench/v4/dot/clang:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	2a1f03ea 	mov	w10, wzr
 94c:	14000006 	b	964 <main+0xcc>
 950:	0b01142c 	add	w12, w1, w1, lsl #5
 954:	1100054a 	add	w10, w10, #0x1
 958:	7110015f 	cmp	w10, #0x400
 95c:	0b0c0161 	add	w1, w11, w12
 960:	540003e0 	b.eq	9dc <main+0x144>  // b.none
 964:	7200243f 	tst	w1, #0x3ff
 968:	540001a0 	b.eq	99c <main+0x104>  // b.none
 96c:	aa1f03ec 	mov	x12, xzr
 970:	2a1f03eb 	mov	w11, wzr
 974:	2a0103ed 	mov	w13, w1
 978:	0b0c01ae 	add	w14, w13, w12
 97c:	b86c790f 	ldr	w15, [x8, x12, lsl #2]
 980:	9100058c 	add	x12, x12, #0x1
 984:	120025ce 	and	w14, w14, #0x3ff
 988:	f110019f 	cmp	x12, #0x400
 98c:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 990:	1b0f2dcb 	madd	w11, w14, w15, w11
 994:	54ffff21 	b.ne	978 <main+0xe0>  // b.any
 998:	17ffffee 	b	950 <main+0xb8>
 99c:	6f00e400 	movi	v0.2d, #0x0
 9a0:	6f00e401 	movi	v1.2d, #0x0
 9a4:	aa1f03eb 	mov	x11, xzr
 9a8:	8b0b010c 	add	x12, x8, x11
 9ac:	8b0b012d 	add	x13, x9, x11
 9b0:	9100816b 	add	x11, x11, #0x20
 9b4:	ad400d82 	ldp	q2, q3, [x12]
 9b8:	f140057f 	cmp	x11, #0x1, lsl #12
 9bc:	ad4015a4 	ldp	q4, q5, [x13]
 9c0:	4ea29480 	mla	v0.4s, v4.4s, v2.4s
 9c4:	4ea394a1 	mla	v1.4s, v5.4s, v3.4s
 9c8:	54ffff01 	b.ne	9a8 <main+0x110>  // b.any
 9cc:	4ea08420 	add	v0.4s, v1.4s, v0.4s
 9d0:	4eb1b800 	addv	s0, v0.4s
 9d4:	1e26000b 	fmov	w11, s0
 9d8:	17ffffde 	b	950 <main+0xb8>
 9dc:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 9e0:	910003fd 	mov	x29, sp
 9e4:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 9e8:	912f8000 	add	x0, x0, #0xbe0
 9ec:	97ffff55 	bl	740 <printf@plt>
 9f0:	2a1f03e0 	mov	w0, wzr
 9f4:	a8c17bfd 	ldp	x29, x30, [sp], #16
 9f8:	d65f03c0 	ret

Disassembly of section .fini:
// dot none

/tmp/bench/v4/dot/none:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	2a1f03ea 	mov	w10, wzr
 94c:	14000006 	b	964 <main+0xcc>
 950:	0b01142c 	add	w12, w1, w1, lsl #5
 954:	1100054a 	add	w10, w10, #0x1
 958:	7110015f 	cmp	w10, #0x400
 95c:	0b0c0161 	add	w1, w11, w12
 960:	540003e0 	b.eq	9dc <main+0x144>  // b.none
 964:	7200243f 	tst	w1, #0x3ff
 968:	540001a0 	b.eq	99c <main+0x104>  // b.none
 96c:	aa1f03ec 	mov	x12, xzr
 970:	2a1f03eb 	mov	w11, wzr
 974:	2a0103ed 	mov	w13, w1
 978:	0b0c01ae 	add	w14, w13, w12
 97c:	b86c790f 	ldr	w15, [x8, x12, lsl #2]
 980:	9100058c 	add	x12, x12, #0x1
 984:	120025ce 	and	w14, w14, #0x3ff
 988:	f110019f 	cmp	x12, #0x400
 98c:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 990:	1b0f2dcb 	madd	w11, w14, w15, w11
 994:	54ffff21 	b.ne	978 <main+0xe0>  // b.any
 998:	17ffffee 	b	950 <main+0xb8>
 99c:	6f00e400 	movi	v0.2d, #0x0
 9a0:	6f00e401 	movi	v1.2d, #0x0
 9a4:	aa1f03eb 	mov	x11, xzr
 9a8:	8b0b010c 	add	x12, x8, x11
 9ac:	8b0b012d 	add	x13, x9, x11
 9b0:	9100816b 	add	x11, x11, #0x20
 9b4:	ad400d82 	ldp	q2, q3, [x12]
 9b8:	f140057f 	cmp	x11, #0x1, lsl #12
 9bc:	ad4015a4 	ldp	q4, q5, [x13]
 9c0:	4ea29480 	mla	v0.4s, v4.4s, v2.4s
 9c4:	4ea394a1 	mla	v1.4s, v5.4s, v3.4s
 9c8:	54ffff01 	b.ne	9a8 <main+0x110>  // b.any
 9cc:	4ea08420 	add	v0.4s, v1.4s, v0.4s
 9d0:	4eb1b800 	addv	s0, v0.4s
 9d4:	1e26000b 	fmov	w11, s0
 9d8:	17ffffde 	b	950 <main+0xb8>
 9dc:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 9e0:	910003fd 	mov	x29, sp
 9e4:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 9e8:	912f8000 	add	x0, x0, #0xbe0
 9ec:	97ffff55 	bl	740 <printf@plt>
 9f0:	2a1f03e0 	mov	w0, wzr
 9f4:	a8c17bfd 	ldp	x29, x30, [sp], #16
 9f8:	d65f03c0 	ret

Disassembly of section .fini:
// dot v3

/tmp/bench/v4/dot/v3:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	2a1f03ea 	mov	w10, wzr
 94c:	14000006 	b	964 <main+0xcc>
 950:	0b01142c 	add	w12, w1, w1, lsl #5
 954:	1100054a 	add	w10, w10, #0x1
 958:	7110015f 	cmp	w10, #0x400
 95c:	0b0c0161 	add	w1, w11, w12
 960:	540003e0 	b.eq	9dc <main+0x144>  // b.none
 964:	7200243f 	tst	w1, #0x3ff
 968:	540001a0 	b.eq	99c <main+0x104>  // b.none
 96c:	aa1f03ec 	mov	x12, xzr
 970:	2a1f03eb 	mov	w11, wzr
 974:	2a0103ed 	mov	w13, w1
 978:	0b0c01ae 	add	w14, w13, w12
 97c:	b86c790f 	ldr	w15, [x8, x12, lsl #2]
 980:	9100058c 	add	x12, x12, #0x1
 984:	120025ce 	and	w14, w14, #0x3ff
 988:	f110019f 	cmp	x12, #0x400
 98c:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 990:	1b0f2dcb 	madd	w11, w14, w15, w11
 994:	54ffff21 	b.ne	978 <main+0xe0>  // b.any
 998:	17ffffee 	b	950 <main+0xb8>
 99c:	6f00e400 	movi	v0.2d, #0x0
 9a0:	6f00e401 	movi	v1.2d, #0x0
 9a4:	aa1f03eb 	mov	x11, xzr
 9a8:	8b0b010c 	add	x12, x8, x11
 9ac:	8b0b012d 	add	x13, x9, x11
 9b0:	9100816b 	add	x11, x11, #0x20
 9b4:	ad400d82 	ldp	q2, q3, [x12]
 9b8:	f140057f 	cmp	x11, #0x1, lsl #12
 9bc:	ad4015a4 	ldp	q4, q5, [x13]
 9c0:	4ea29480 	mla	v0.4s, v4.4s, v2.4s
 9c4:	4ea394a1 	mla	v1.4s, v5.4s, v3.4s
 9c8:	54ffff01 	b.ne	9a8 <main+0x110>  // b.any
 9cc:	4ea08420 	add	v0.4s, v1.4s, v0.4s
 9d0:	4eb1b800 	addv	s0, v0.4s
 9d4:	1e26000b 	fmov	w11, s0
 9d8:	17ffffde 	b	950 <main+0xb8>
 9dc:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 9e0:	910003fd 	mov	x29, sp
 9e4:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 9e8:	912f8000 	add	x0, x0, #0xbe0
 9ec:	97ffff55 	bl	740 <printf@plt>
 9f0:	2a1f03e0 	mov	w0, wzr
 9f4:	a8c17bfd 	ldp	x29, x30, [sp], #16
 9f8:	d65f03c0 	ret

Disassembly of section .fini:
// dot all

/tmp/bench/v4/dot/all:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 94c:	910003fd 	mov	x29, sp
 950:	2a1f03ea 	mov	w10, wzr
 954:	5280800b 	mov	w11, #0x400                 	// #1024
 958:	14000006 	b	970 <main+0xd8>
 95c:	0b01142c 	add	w12, w1, w1, lsl #5
 960:	1100054a 	add	w10, w10, #0x1
 964:	7110015f 	cmp	w10, #0x400
 968:	0b0c01c1 	add	w1, w14, w12
 96c:	54000720 	b.eq	a50 <main+0x1b8>  // b.none
 970:	aa1f03ed 	mov	x13, xzr
 974:	2a1f03ee 	mov	w14, wzr
 978:	14000004 	b	988 <main+0xf0>
 97c:	f110019f 	cmp	x12, #0x400
 980:	aa0c03ed 	mov	x13, x12
 984:	54fffec0 	b.eq	95c <main+0xc4>  // b.none
 988:	0b0d002c 	add	w12, w1, w13
 98c:	1200258f 	and	w15, w12, #0x3ff
 990:	4b0d016c 	sub	w12, w11, w13
 994:	4b0f0170 	sub	w16, w11, w15
 998:	6b10019f 	cmp	w12, w16
 99c:	1a903191 	csel	w17, w12, w16, cc	// cc = lo, ul, last
 9a0:	7100223f 	cmp	w17, #0x8
 9a4:	8b1101ac 	add	x12, x13, x17
 9a8:	540001a2 	b.cs	9dc <main+0x144>  // b.hs, b.nlast
 9ac:	aa0d03f0 	mov	x16, x13
 9b0:	0b1001f1 	add	w17, w15, w16
 9b4:	8b10090f 	add	x15, x8, x16, lsl #2
 9b8:	cb100190 	sub	x16, x12, x16
 9bc:	4b0d022d 	sub	w13, w17, w13
 9c0:	b84045f1 	ldr	w17, [x15], #4
 9c4:	b86d5932 	ldr	w18, [x9, w13, uxtw #2]
 9c8:	f1000610 	subs	x16, x16, #0x1
 9cc:	110005ad 	add	w13, w13, #0x1
 9d0:	1b113a4e 	madd	w14, w18, w17, w14
 9d4:	54ffff61 	b.ne	9c0 <main+0x128>  // b.any
 9d8:	17ffffe9 	b	97c <main+0xe4>
 9dc:	d1000630 	sub	x16, x17, #0x1
 9e0:	2b1001ff 	cmn	w15, w16
 9e4:	54fffe42 	b.cs	9ac <main+0x114>  // b.hs, b.nlast
 9e8:	d360fe10 	lsr	x16, x16, #32
 9ec:	b5fffe10 	cbnz	x16, 9ac <main+0x114>
 9f0:	6f00e400 	movi	v0.2d, #0x0
 9f4:	6f00e401 	movi	v1.2d, #0x0
 9f8:	8b0d0912 	add	x18, x8, x13, lsl #2
 9fc:	2a0f03e2 	mov	w2, w15
 a00:	91004252 	add	x18, x18, #0x10
 a04:	4e041dc0 	mov	v0.s[0], w14
 a08:	927d1e2e 	and	x14, x17, #0x7f8
 a0c:	8b0e01b0 	add	x16, x13, x14
 a10:	aa0e03e0 	mov	x0, x14
 a14:	8b224923 	add	x3, x9, w2, uxtw #2
 a18:	ad7f8e42 	ldp	q2, q3, [x18, #-16]
 a1c:	f1002000 	subs	x0, x0, #0x8
 a20:	11002042 	add	w2, w2, #0x8
 a24:	91008252 	add	x18, x18, #0x20
 a28:	ad401464 	ldp	q4, q5, [x3]
 a2c:	4ea29480 	mla	v0.4s, v4.4s, v2.4s
 a30:	4ea394a1 	mla	v1.4s, v5.4s, v3.4s
 a34:	54ffff01 	b.ne	a14 <main+0x17c>  // b.any
 a38:	4ea08420 	add	v0.4s, v1.4s, v0.4s
 a3c:	eb1101df 	cmp	x14, x17
 a40:	4eb1b800 	addv	s0, v0.4s
 a44:	1e26000e 	fmov	w14, s0
 a48:	54fff9a0 	b.eq	97c <main+0xe4>  // b.none
 a4c:	17ffffd9 	b	9b0 <main+0x118>
 a50:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 a54:	91313000 	add	x0, x0, #0xc4c
 a58:	97ffff3a 	bl	740 <printf@plt>
 a5c:	2a1f03e0 	mov	w0, wzr
 a60:	a8c17bfd 	ldp	x29, x30, [sp], #16
 a64:	d65f03c0 	ret

Disassembly of section .fini:
// dot ring

/tmp/bench/v4/dot/ring:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 94c:	910003fd 	mov	x29, sp
 950:	2a1f03ea 	mov	w10, wzr
 954:	5280800b 	mov	w11, #0x400                 	// #1024
 958:	14000006 	b	970 <main+0xd8>
 95c:	0b01142c 	add	w12, w1, w1, lsl #5
 960:	1100054a 	add	w10, w10, #0x1
 964:	7110015f 	cmp	w10, #0x400
 968:	0b0c01c1 	add	w1, w14, w12
 96c:	54000720 	b.eq	a50 <main+0x1b8>  // b.none
 970:	aa1f03ed 	mov	x13, xzr
 974:	2a1f03ee 	mov	w14, wzr
 978:	14000004 	b	988 <main+0xf0>
 97c:	f110019f 	cmp	x12, #0x400
 980:	aa0c03ed 	mov	x13, x12
 984:	54fffec0 	b.eq	95c <main+0xc4>  // b.none
 988:	0b0d002c 	add	w12, w1, w13
 98c:	1200258f 	and	w15, w12, #0x3ff
 990:	4b0d016c 	sub	w12, w11, w13
 994:	4b0f0170 	sub	w16, w11, w15
 998:	6b10019f 	cmp	w12, w16
 99c:	1a903191 	csel	w17, w12, w16, cc	// cc = lo, ul, last
 9a0:	7100223f 	cmp	w17, #0x8
 9a4:	8b1101ac 	add	x12, x13, x17
 9a8:	540001a2 	b.cs	9dc <main+0x144>  // b.hs, b.nlast
 9ac:	aa0d03f0 	mov	x16, x13
 9b0:	0b1001f1 	add	w17, w15, w16
 9b4:	8b10090f 	add	x15, x8, x16, lsl #2
 9b8:	cb100190 	sub	x16, x12, x16
 9bc:	4b0d022d 	sub	w13, w17, w13
 9c0:	b84045f1 	ldr	w17, [x15], #4
 9c4:	b86d5932 	ldr	w18, [x9, w13, uxtw #2]
 9c8:	f1000610 	subs	x16, x16, #0x1
 9cc:	110005ad 	add	w13, w13, #0x1
 9d0:	1b113a4e 	madd	w14, w18, w17, w14
 9d4:	54ffff61 	b.ne	9c0 <main+0x128>  // b.any
 9d8:	17ffffe9 	b	97c <main+0xe4>
 9dc:	d1000630 	sub	x16, x17, #0x1
 9e0:	2b1001ff 	cmn	w15, w16
 9e4:	54fffe42 	b.cs	9ac <main+0x114>  // b.hs, b.nlast
 9e8:	d360fe10 	lsr	x16, x16, #32
 9ec:	b5fffe10 	cbnz	x16, 9ac <main+0x114>
 9f0:	6f00e400 	movi	v0.2d, #0x0
 9f4:	6f00e401 	movi	v1.2d, #0x0
 9f8:	8b0d0912 	add	x18, x8, x13, lsl #2
 9fc:	2a0f03e2 	mov	w2, w15
 a00:	91004252 	add	x18, x18, #0x10
 a04:	4e041dc0 	mov	v0.s[0], w14
 a08:	927d1e2e 	and	x14, x17, #0x7f8
 a0c:	8b0e01b0 	add	x16, x13, x14
 a10:	aa0e03e0 	mov	x0, x14
 a14:	8b224923 	add	x3, x9, w2, uxtw #2
 a18:	ad7f8e42 	ldp	q2, q3, [x18, #-16]
 a1c:	f1002000 	subs	x0, x0, #0x8
 a20:	11002042 	add	w2, w2, #0x8
 a24:	91008252 	add	x18, x18, #0x20
 a28:	ad401464 	ldp	q4, q5, [x3]
 a2c:	4ea29480 	mla	v0.4s, v4.4s, v2.4s
 a30:	4ea394a1 	mla	v1.4s, v5.4s, v3.4s
 a34:	54ffff01 	b.ne	a14 <main+0x17c>  // b.any
 a38:	4ea08420 	add	v0.4s, v1.4s, v0.4s
 a3c:	eb1101df 	cmp	x14, x17
 a40:	4eb1b800 	addv	s0, v0.4s
 a44:	1e26000e 	fmov	w14, s0
 a48:	54fff9a0 	b.eq	97c <main+0xe4>  // b.none
 a4c:	17ffffd9 	b	9b0 <main+0x118>
 a50:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 a54:	91313000 	add	x0, x0, #0xc4c
 a58:	97ffff3a 	bl	740 <printf@plt>
 a5c:	2a1f03e0 	mov	w0, wzr
 a60:	a8c17bfd 	ldp	x29, x30, [sp], #16
 a64:	d65f03c0 	ret

Disassembly of section .fini:
// dot gcc3

/tmp/bench/v4/dot/gcc3:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000780 <main>:
 780:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 784:	90000100 	adrp	x0, 20000 <exit@GLIBC_2.17>
 788:	90000005 	adrp	x5, 0 <__abi_tag-0x278>
 78c:	910003fd 	mov	x29, sp
 790:	b9405002 	ldr	w2, [x0, #80]
 794:	90000001 	adrp	x1, 0 <__abi_tag-0x278>
 798:	3dc308a7 	ldr	q7, [x5, #3104]
 79c:	90000005 	adrp	x5, 0 <__abi_tag-0x278>
 7a0:	4f000496 	movi	v22.4s, #0x4
 7a4:	b0000106 	adrp	x6, 21000 <b+0xf90>
 7a8:	4f0104b5 	movi	v21.4s, #0x25
 7ac:	90000104 	adrp	x4, 20000 <exit@GLIBC_2.17>
 7b0:	4e040c44 	dup	v4.4s, w2
 7b4:	9101c0c3 	add	x3, x6, #0x70
 7b8:	4f070774 	movi	v20.4s, #0xfb
 7bc:	d2800000 	mov	x0, #0x0                   	// #0
 7c0:	4f0107b3 	movi	v19.4s, #0x3d
 7c4:	3dc30ca6 	ldr	q6, [x5, #3120]
 7c8:	4f070632 	movi	v18.4s, #0xf1
 7cc:	3dc30425 	ldr	q5, [x1, #3088]
 7d0:	9101c081 	add	x1, x4, #0x70
 7d4:	4ea51ca2 	mov	v2.16b, v5.16b
 7d8:	4ea41c81 	mov	v1.16b, v4.16b
 7dc:	4ea41c80 	mov	v0.16b, v4.16b
 7e0:	4eb684a5 	add	v5.4s, v5.4s, v22.4s
 7e4:	4eb59441 	mla	v1.4s, v2.4s, v21.4s
 7e8:	4eb39440 	mla	v0.4s, v2.4s, v19.4s
 7ec:	2ea7c023 	umull	v3.2d, v1.2s, v7.2s
 7f0:	6ea7c031 	umull2	v17.2d, v1.4s, v7.4s
 7f4:	2ea6c002 	umull	v2.2d, v0.2s, v6.2s
 7f8:	6ea6c010 	umull2	v16.2d, v0.4s, v6.4s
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
 828:	4f000492 	movi	v18.4s, #0x4
 82c:	9101c084 	add	x4, x4, #0x70
 830:	4f00c471 	movi	v17.4s, #0x3, msl #8
 834:	52808003 	mov	w3, #0x400                 	// #1024
 838:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 83c:	9101c0c1 	add	x1, x6, #0x70
 840:	4f000400 	movi	v0.4s, #0x0
 844:	91400425 	add	x5, x1, #0x1, lsl #12
 848:	3dc30403 	ldr	q3, [x0, #3088]
 84c:	4ea31c61 	mov	v1.16b, v3.16b
 850:	3cc10425 	ldr	q5, [x1], #16
 854:	4eb28463 	add	v3.4s, v3.4s, v18.4s
 858:	4ea18481 	add	v1.4s, v4.4s, v1.4s
 85c:	4e311c21 	and	v1.16b, v1.16b, v17.16b
 860:	9e660020 	fmov	x0, d1
 864:	0e0c3c28 	mov	w8, v1.s[1]
 868:	0e143c27 	mov	w7, v1.s[2]
 86c:	bc605882 	ldr	s2, [x4, w0, uxtw #2]
 870:	0e1c3c20 	mov	w0, v1.s[3]
 874:	bc685890 	ldr	s16, [x4, w8, uxtw #2]
 878:	bc675887 	ldr	s7, [x4, w7, uxtw #2]
 87c:	4ea21c41 	mov	v1.16b, v2.16b
 880:	bc605886 	ldr	s6, [x4, w0, uxtw #2]
 884:	6e0c0601 	mov	v1.s[1], v16.s[0]
 888:	6e1404e1 	mov	v1.s[2], v7.s[0]
 88c:	6e1c04c1 	mov	v1.s[3], v6.s[0]
 890:	4ea59420 	mla	v0.4s, v1.4s, v5.4s
 894:	eb0100bf 	cmp	x5, x1
 898:	54fffda1 	b.ne	84c <main+0xcc>  // b.any
 89c:	4eb1b800 	addv	s0, v0.4s
 8a0:	0b021442 	add	w2, w2, w2, lsl #5
 8a4:	71000463 	subs	w3, w3, #0x1
 8a8:	1e260000 	fmov	w0, s0
 8ac:	0b000042 	add	w2, w2, w0
 8b0:	54000060 	b.eq	8bc <main+0x13c>  // b.none
 8b4:	4e040c44 	dup	v4.4s, w2
 8b8:	17ffffe0 	b	838 <main+0xb8>
 8bc:	90000001 	adrp	x1, 0 <__abi_tag-0x278>
 8c0:	52800040 	mov	w0, #0x2                   	// #2
 8c4:	91302021 	add	x1, x1, #0xc08
 8c8:	97ffff96 	bl	720 <__printf_chk@plt>
 8cc:	52800000 	mov	w0, #0x0                   	// #0
 8d0:	a8c17bfd 	ldp	x29, x30, [sp], #16
 8d4:	d65f03c0 	ret

Disassembly of section .fini:
// dot clang3

/tmp/bench/v4/dot/clang3:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	2a1f03ea 	mov	w10, wzr
 94c:	14000006 	b	964 <main+0xcc>
 950:	0b01142c 	add	w12, w1, w1, lsl #5
 954:	1100054a 	add	w10, w10, #0x1
 958:	7110015f 	cmp	w10, #0x400
 95c:	0b0c0161 	add	w1, w11, w12
 960:	540003e0 	b.eq	9dc <main+0x144>  // b.none
 964:	7200243f 	tst	w1, #0x3ff
 968:	540001a0 	b.eq	99c <main+0x104>  // b.none
 96c:	aa1f03ec 	mov	x12, xzr
 970:	2a1f03eb 	mov	w11, wzr
 974:	2a0103ed 	mov	w13, w1
 978:	0b0c01ae 	add	w14, w13, w12
 97c:	b86c790f 	ldr	w15, [x8, x12, lsl #2]
 980:	9100058c 	add	x12, x12, #0x1
 984:	120025ce 	and	w14, w14, #0x3ff
 988:	f110019f 	cmp	x12, #0x400
 98c:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 990:	1b0f2dcb 	madd	w11, w14, w15, w11
 994:	54ffff21 	b.ne	978 <main+0xe0>  // b.any
 998:	17ffffee 	b	950 <main+0xb8>
 99c:	6f00e400 	movi	v0.2d, #0x0
 9a0:	6f00e401 	movi	v1.2d, #0x0
 9a4:	aa1f03eb 	mov	x11, xzr
 9a8:	8b0b010c 	add	x12, x8, x11
 9ac:	8b0b012d 	add	x13, x9, x11
 9b0:	9100816b 	add	x11, x11, #0x20
 9b4:	ad400d82 	ldp	q2, q3, [x12]
 9b8:	f140057f 	cmp	x11, #0x1, lsl #12
 9bc:	ad4015a4 	ldp	q4, q5, [x13]
 9c0:	4ea29480 	mla	v0.4s, v4.4s, v2.4s
 9c4:	4ea394a1 	mla	v1.4s, v5.4s, v3.4s
 9c8:	54ffff01 	b.ne	9a8 <main+0x110>  // b.any
 9cc:	4ea08420 	add	v0.4s, v1.4s, v0.4s
 9d0:	4eb1b800 	addv	s0, v0.4s
 9d4:	1e26000b 	fmov	w11, s0
 9d8:	17ffffde 	b	950 <main+0xb8>
 9dc:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 9e0:	910003fd 	mov	x29, sp
 9e4:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 9e8:	912f8000 	add	x0, x0, #0xbe0
 9ec:	97ffff55 	bl	740 <printf@plt>
 9f0:	2a1f03e0 	mov	w0, wzr
 9f4:	a8c17bfd 	ldp	x29, x30, [sp], #16
 9f8:	d65f03c0 	ret

Disassembly of section .fini:
// weighted_diff gcc

/tmp/bench/v4/weighted_diff/gcc:     file format elf64-littleaarch64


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
 798:	3dc2f887 	ldr	q7, [x4, #3040]
 79c:	90000004 	adrp	x4, 0 <__abi_tag-0x278>
 7a0:	4f000496 	movi	v22.4s, #0x4
 7a4:	b000010a 	adrp	x10, 21000 <b+0xf90>
 7a8:	4f0104b5 	movi	v21.4s, #0x25
 7ac:	9000010b 	adrp	x11, 20000 <exit@GLIBC_2.17>
 7b0:	4e040c46 	dup	v6.4s, w2
 7b4:	9101c143 	add	x3, x10, #0x70
 7b8:	4f070774 	movi	v20.4s, #0xfb
 7bc:	d2800000 	mov	x0, #0x0                   	// #0
 7c0:	4f0107b3 	movi	v19.4s, #0x3d
 7c4:	3dc2fc85 	ldr	q5, [x4, #3056]
 7c8:	4f070632 	movi	v18.4s, #0xf1
 7cc:	3dc2f424 	ldr	q4, [x1, #3024]
 7d0:	9101c161 	add	x1, x11, #0x70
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
 828:	9101c16b 	add	x11, x11, #0x70
 82c:	52808004 	mov	w4, #0x400                 	// #1024
 830:	9101c141 	add	x1, x10, #0x70
 834:	2a0203e5 	mov	w5, w2
 838:	91400429 	add	x9, x1, #0x1, lsl #12
 83c:	52800000 	mov	w0, #0x0                   	// #0
 840:	924024a3 	and	x3, x5, #0x3ff
 844:	b8404428 	ldr	w8, [x1], #4
 848:	110004a5 	add	w5, w5, #0x1
 84c:	0b080006 	add	w6, w0, w8
 850:	b8637967 	ldr	w7, [x11, x3, lsl #2]
 854:	4b0800e3 	sub	w3, w7, w8
 858:	6b07011f 	cmp	w8, w7
 85c:	4b0700c6 	sub	w6, w6, w7
 860:	0b030463 	add	w3, w3, w3, lsl #1
 864:	0b030000 	add	w0, w0, w3
 868:	1a8080c0 	csel	w0, w6, w0, hi	// hi = pmore
 86c:	eb09003f 	cmp	x1, x9
 870:	54fffe81 	b.ne	840 <main+0xc0>  // b.any
 874:	0b021442 	add	w2, w2, w2, lsl #5
 878:	71000484 	subs	w4, w4, #0x1
 87c:	0b000042 	add	w2, w2, w0
 880:	54fffd81 	b.ne	830 <main+0xb0>  // b.any
 884:	90000001 	adrp	x1, 0 <__abi_tag-0x278>
 888:	52800040 	mov	w0, #0x2                   	// #2
 88c:	912f2021 	add	x1, x1, #0xbc8
 890:	97ffffa4 	bl	720 <__printf_chk@plt>
 894:	52800000 	mov	w0, #0x0                   	// #0
 898:	a8c17bfd 	ldp	x29, x30, [sp], #16
 89c:	d65f03c0 	ret

Disassembly of section .fini:
// weighted_diff clang

/tmp/bench/v4/weighted_diff/clang:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	4f000460 	movi	v0.4s, #0x3
 94c:	2a1f03ea 	mov	w10, wzr
 950:	14000006 	b	968 <main+0xd0>
 954:	0b01142c 	add	w12, w1, w1, lsl #5
 958:	1100054a 	add	w10, w10, #0x1
 95c:	7110015f 	cmp	w10, #0x400
 960:	0b0c0161 	add	w1, w11, w12
 964:	540005a0 	b.eq	a18 <main+0x180>  // b.none
 968:	7200243f 	tst	w1, #0x3ff
 96c:	54000220 	b.eq	9b0 <main+0x118>  // b.none
 970:	aa1f03ec 	mov	x12, xzr
 974:	2a1f03eb 	mov	w11, wzr
 978:	2a0103ed 	mov	w13, w1
 97c:	0b0c01ae 	add	w14, w13, w12
 980:	b86c790f 	ldr	w15, [x8, x12, lsl #2]
 984:	9100058c 	add	x12, x12, #0x1
 988:	120025ce 	and	w14, w14, #0x3ff
 98c:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 990:	4b0f01d0 	sub	w16, w14, w15
 994:	6b0e01ee 	subs	w14, w15, w14
 998:	0b100610 	add	w16, w16, w16, lsl #1
 99c:	1a9081ce 	csel	w14, w14, w16, hi	// hi = pmore
 9a0:	f110019f 	cmp	x12, #0x400
 9a4:	0b0b01cb 	add	w11, w14, w11
 9a8:	54fffea1 	b.ne	97c <main+0xe4>  // b.any
 9ac:	17ffffea 	b	954 <main+0xbc>
 9b0:	6f00e401 	movi	v1.2d, #0x0
 9b4:	6f00e402 	movi	v2.2d, #0x0
 9b8:	aa1f03eb 	mov	x11, xzr
 9bc:	8b0b010c 	add	x12, x8, x11
 9c0:	8b0b012d 	add	x13, x9, x11
 9c4:	9100816b 	add	x11, x11, #0x20
 9c8:	ad401183 	ldp	q3, q4, [x12]
 9cc:	f140057f 	cmp	x11, #0x1, lsl #12
 9d0:	ad4019a5 	ldp	q5, q6, [x13]
 9d4:	6ea384a7 	sub	v7.4s, v5.4s, v3.4s
 9d8:	6ea484d0 	sub	v16.4s, v6.4s, v4.4s
 9dc:	6ea58471 	sub	v17.4s, v3.4s, v5.4s
 9e0:	6ea68492 	sub	v18.4s, v4.4s, v6.4s
 9e4:	6ea53463 	cmhi	v3.4s, v3.4s, v5.4s
 9e8:	6ea63484 	cmhi	v4.4s, v4.4s, v6.4s
 9ec:	4ea09ce7 	mul	v7.4s, v7.4s, v0.4s
 9f0:	4ea09e10 	mul	v16.4s, v16.4s, v0.4s
 9f4:	6e671e23 	bsl	v3.16b, v17.16b, v7.16b
 9f8:	6e701e44 	bsl	v4.16b, v18.16b, v16.16b
 9fc:	4ea18461 	add	v1.4s, v3.4s, v1.4s
 a00:	4ea28482 	add	v2.4s, v4.4s, v2.4s
 a04:	54fffdc1 	b.ne	9bc <main+0x124>  // b.any
 a08:	4ea18441 	add	v1.4s, v2.4s, v1.4s
 a0c:	4eb1b821 	addv	s1, v1.4s
 a10:	1e26002b 	fmov	w11, s1
 a14:	17ffffd0 	b	954 <main+0xbc>
 a18:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 a1c:	910003fd 	mov	x29, sp
 a20:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 a24:	91307000 	add	x0, x0, #0xc1c
 a28:	97ffff46 	bl	740 <printf@plt>
 a2c:	2a1f03e0 	mov	w0, wzr
 a30:	a8c17bfd 	ldp	x29, x30, [sp], #16
 a34:	d65f03c0 	ret

Disassembly of section .fini:
// weighted_diff none

/tmp/bench/v4/weighted_diff/none:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	4f000460 	movi	v0.4s, #0x3
 94c:	2a1f03ea 	mov	w10, wzr
 950:	14000006 	b	968 <main+0xd0>
 954:	0b01142c 	add	w12, w1, w1, lsl #5
 958:	1100054a 	add	w10, w10, #0x1
 95c:	7110015f 	cmp	w10, #0x400
 960:	0b0c0161 	add	w1, w11, w12
 964:	540005a0 	b.eq	a18 <main+0x180>  // b.none
 968:	7200243f 	tst	w1, #0x3ff
 96c:	54000220 	b.eq	9b0 <main+0x118>  // b.none
 970:	aa1f03ec 	mov	x12, xzr
 974:	2a1f03eb 	mov	w11, wzr
 978:	2a0103ed 	mov	w13, w1
 97c:	0b0c01ae 	add	w14, w13, w12
 980:	b86c790f 	ldr	w15, [x8, x12, lsl #2]
 984:	9100058c 	add	x12, x12, #0x1
 988:	120025ce 	and	w14, w14, #0x3ff
 98c:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 990:	4b0f01d0 	sub	w16, w14, w15
 994:	6b0e01ee 	subs	w14, w15, w14
 998:	0b100610 	add	w16, w16, w16, lsl #1
 99c:	1a9081ce 	csel	w14, w14, w16, hi	// hi = pmore
 9a0:	f110019f 	cmp	x12, #0x400
 9a4:	0b0b01cb 	add	w11, w14, w11
 9a8:	54fffea1 	b.ne	97c <main+0xe4>  // b.any
 9ac:	17ffffea 	b	954 <main+0xbc>
 9b0:	6f00e401 	movi	v1.2d, #0x0
 9b4:	6f00e402 	movi	v2.2d, #0x0
 9b8:	aa1f03eb 	mov	x11, xzr
 9bc:	8b0b010c 	add	x12, x8, x11
 9c0:	8b0b012d 	add	x13, x9, x11
 9c4:	9100816b 	add	x11, x11, #0x20
 9c8:	ad401183 	ldp	q3, q4, [x12]
 9cc:	f140057f 	cmp	x11, #0x1, lsl #12
 9d0:	ad4019a5 	ldp	q5, q6, [x13]
 9d4:	6ea384a7 	sub	v7.4s, v5.4s, v3.4s
 9d8:	6ea484d0 	sub	v16.4s, v6.4s, v4.4s
 9dc:	6ea58471 	sub	v17.4s, v3.4s, v5.4s
 9e0:	6ea68492 	sub	v18.4s, v4.4s, v6.4s
 9e4:	6ea53463 	cmhi	v3.4s, v3.4s, v5.4s
 9e8:	6ea63484 	cmhi	v4.4s, v4.4s, v6.4s
 9ec:	4ea09ce7 	mul	v7.4s, v7.4s, v0.4s
 9f0:	4ea09e10 	mul	v16.4s, v16.4s, v0.4s
 9f4:	6e671e23 	bsl	v3.16b, v17.16b, v7.16b
 9f8:	6e701e44 	bsl	v4.16b, v18.16b, v16.16b
 9fc:	4ea18461 	add	v1.4s, v3.4s, v1.4s
 a00:	4ea28482 	add	v2.4s, v4.4s, v2.4s
 a04:	54fffdc1 	b.ne	9bc <main+0x124>  // b.any
 a08:	4ea18441 	add	v1.4s, v2.4s, v1.4s
 a0c:	4eb1b821 	addv	s1, v1.4s
 a10:	1e26002b 	fmov	w11, s1
 a14:	17ffffd0 	b	954 <main+0xbc>
 a18:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 a1c:	910003fd 	mov	x29, sp
 a20:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 a24:	91307000 	add	x0, x0, #0xc1c
 a28:	97ffff46 	bl	740 <printf@plt>
 a2c:	2a1f03e0 	mov	w0, wzr
 a30:	a8c17bfd 	ldp	x29, x30, [sp], #16
 a34:	d65f03c0 	ret

Disassembly of section .fini:
// weighted_diff v3

/tmp/bench/v4/weighted_diff/v3:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	4f000460 	movi	v0.4s, #0x3
 94c:	2a1f03ea 	mov	w10, wzr
 950:	14000006 	b	968 <main+0xd0>
 954:	0b01142c 	add	w12, w1, w1, lsl #5
 958:	1100054a 	add	w10, w10, #0x1
 95c:	7110015f 	cmp	w10, #0x400
 960:	0b0c0161 	add	w1, w11, w12
 964:	540005a0 	b.eq	a18 <main+0x180>  // b.none
 968:	7200243f 	tst	w1, #0x3ff
 96c:	54000220 	b.eq	9b0 <main+0x118>  // b.none
 970:	aa1f03ec 	mov	x12, xzr
 974:	2a1f03eb 	mov	w11, wzr
 978:	2a0103ed 	mov	w13, w1
 97c:	0b0c01ae 	add	w14, w13, w12
 980:	b86c790f 	ldr	w15, [x8, x12, lsl #2]
 984:	9100058c 	add	x12, x12, #0x1
 988:	120025ce 	and	w14, w14, #0x3ff
 98c:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 990:	4b0f01d0 	sub	w16, w14, w15
 994:	6b0e01ee 	subs	w14, w15, w14
 998:	0b100610 	add	w16, w16, w16, lsl #1
 99c:	1a9081ce 	csel	w14, w14, w16, hi	// hi = pmore
 9a0:	f110019f 	cmp	x12, #0x400
 9a4:	0b0b01cb 	add	w11, w14, w11
 9a8:	54fffea1 	b.ne	97c <main+0xe4>  // b.any
 9ac:	17ffffea 	b	954 <main+0xbc>
 9b0:	6f00e401 	movi	v1.2d, #0x0
 9b4:	6f00e402 	movi	v2.2d, #0x0
 9b8:	aa1f03eb 	mov	x11, xzr
 9bc:	8b0b010c 	add	x12, x8, x11
 9c0:	8b0b012d 	add	x13, x9, x11
 9c4:	9100816b 	add	x11, x11, #0x20
 9c8:	ad4019a3 	ldp	q3, q6, [x13]
 9cc:	f140057f 	cmp	x11, #0x1, lsl #12
 9d0:	ad401584 	ldp	q4, q5, [x12]
 9d4:	6ea48467 	sub	v7.4s, v3.4s, v4.4s
 9d8:	6ea584d0 	sub	v16.4s, v6.4s, v5.4s
 9dc:	6ea38491 	sub	v17.4s, v4.4s, v3.4s
 9e0:	6ea684b2 	sub	v18.4s, v5.4s, v6.4s
 9e4:	6ea33483 	cmhi	v3.4s, v4.4s, v3.4s
 9e8:	6ea634a4 	cmhi	v4.4s, v5.4s, v6.4s
 9ec:	4ea09ce7 	mul	v7.4s, v7.4s, v0.4s
 9f0:	4ea09e10 	mul	v16.4s, v16.4s, v0.4s
 9f4:	6e671e23 	bsl	v3.16b, v17.16b, v7.16b
 9f8:	6e701e44 	bsl	v4.16b, v18.16b, v16.16b
 9fc:	4ea18461 	add	v1.4s, v3.4s, v1.4s
 a00:	4ea28482 	add	v2.4s, v4.4s, v2.4s
 a04:	54fffdc1 	b.ne	9bc <main+0x124>  // b.any
 a08:	4ea18441 	add	v1.4s, v2.4s, v1.4s
 a0c:	4eb1b821 	addv	s1, v1.4s
 a10:	1e26002b 	fmov	w11, s1
 a14:	17ffffd0 	b	954 <main+0xbc>
 a18:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 a1c:	910003fd 	mov	x29, sp
 a20:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 a24:	91307000 	add	x0, x0, #0xc1c
 a28:	97ffff46 	bl	740 <printf@plt>
 a2c:	2a1f03e0 	mov	w0, wzr
 a30:	a8c17bfd 	ldp	x29, x30, [sp], #16
 a34:	d65f03c0 	ret

Disassembly of section .fini:
// weighted_diff all

/tmp/bench/v4/weighted_diff/all:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 94c:	910003fd 	mov	x29, sp
 950:	4f000460 	movi	v0.4s, #0x3
 954:	2a1f03ea 	mov	w10, wzr
 958:	5280800b 	mov	w11, #0x400                 	// #1024
 95c:	14000006 	b	974 <main+0xdc>
 960:	0b01142c 	add	w12, w1, w1, lsl #5
 964:	1100054a 	add	w10, w10, #0x1
 968:	7110015f 	cmp	w10, #0x400
 96c:	0b0c01c1 	add	w1, w14, w12
 970:	540008e0 	b.eq	a8c <main+0x1f4>  // b.none
 974:	aa1f03ed 	mov	x13, xzr
 978:	2a1f03ee 	mov	w14, wzr
 97c:	14000004 	b	98c <main+0xf4>
 980:	f110019f 	cmp	x12, #0x400
 984:	aa0c03ed 	mov	x13, x12
 988:	54fffec0 	b.eq	960 <main+0xc8>  // b.none
 98c:	0b0d002c 	add	w12, w1, w13
 990:	1200258f 	and	w15, w12, #0x3ff
 994:	4b0d016c 	sub	w12, w11, w13
 998:	4b0f0170 	sub	w16, w11, w15
 99c:	6b10019f 	cmp	w12, w16
 9a0:	1a903191 	csel	w17, w12, w16, cc	// cc = lo, ul, last
 9a4:	7100223f 	cmp	w17, #0x8
 9a8:	8b1101ac 	add	x12, x13, x17
 9ac:	54000222 	b.cs	9f0 <main+0x158>  // b.hs, b.nlast
 9b0:	aa0d03f0 	mov	x16, x13
 9b4:	0b1001f1 	add	w17, w15, w16
 9b8:	8b10090f 	add	x15, x8, x16, lsl #2
 9bc:	cb100190 	sub	x16, x12, x16
 9c0:	4b0d022d 	sub	w13, w17, w13
 9c4:	b84045f1 	ldr	w17, [x15], #4
 9c8:	b86d5932 	ldr	w18, [x9, w13, uxtw #2]
 9cc:	110005ad 	add	w13, w13, #0x1
 9d0:	4b110240 	sub	w0, w18, w17
 9d4:	6b120231 	subs	w17, w17, w18
 9d8:	0b000400 	add	w0, w0, w0, lsl #1
 9dc:	1a808231 	csel	w17, w17, w0, hi	// hi = pmore
 9e0:	f1000610 	subs	x16, x16, #0x1
 9e4:	0b0e022e 	add	w14, w17, w14
 9e8:	54fffee1 	b.ne	9c4 <main+0x12c>  // b.any
 9ec:	17ffffe5 	b	980 <main+0xe8>
 9f0:	d1000630 	sub	x16, x17, #0x1
 9f4:	2b1001ff 	cmn	w15, w16
 9f8:	54fffdc2 	b.cs	9b0 <main+0x118>  // b.hs, b.nlast
 9fc:	d360fe10 	lsr	x16, x16, #32
 a00:	b5fffd90 	cbnz	x16, 9b0 <main+0x118>
 a04:	6f00e401 	movi	v1.2d, #0x0
 a08:	6f00e402 	movi	v2.2d, #0x0
 a0c:	8b0d0912 	add	x18, x8, x13, lsl #2
 a10:	2a0f03e2 	mov	w2, w15
 a14:	91004252 	add	x18, x18, #0x10
 a18:	4e041dc1 	mov	v1.s[0], w14
 a1c:	927d1e2e 	and	x14, x17, #0x7f8
 a20:	8b0e01b0 	add	x16, x13, x14
 a24:	aa0e03e0 	mov	x0, x14
 a28:	8b224923 	add	x3, x9, w2, uxtw #2
 a2c:	ad7f9644 	ldp	q4, q5, [x18, #-16]
 a30:	f1002000 	subs	x0, x0, #0x8
 a34:	11002042 	add	w2, w2, #0x8
 a38:	91008252 	add	x18, x18, #0x20
 a3c:	ad401863 	ldp	q3, q6, [x3]
 a40:	6ea48467 	sub	v7.4s, v3.4s, v4.4s
 a44:	6ea584d0 	sub	v16.4s, v6.4s, v5.4s
 a48:	6ea38491 	sub	v17.4s, v4.4s, v3.4s
 a4c:	6ea684b2 	sub	v18.4s, v5.4s, v6.4s
 a50:	6ea33483 	cmhi	v3.4s, v4.4s, v3.4s
 a54:	6ea634a4 	cmhi	v4.4s, v5.4s, v6.4s
 a58:	4ea09ce7 	mul	v7.4s, v7.4s, v0.4s
 a5c:	4ea09e10 	mul	v16.4s, v16.4s, v0.4s
 a60:	6e671e23 	bsl	v3.16b, v17.16b, v7.16b
 a64:	6e701e44 	bsl	v4.16b, v18.16b, v16.16b
 a68:	4ea18461 	add	v1.4s, v3.4s, v1.4s
 a6c:	4ea28482 	add	v2.4s, v4.4s, v2.4s
 a70:	54fffdc1 	b.ne	a28 <main+0x190>  // b.any
 a74:	4ea18441 	add	v1.4s, v2.4s, v1.4s
 a78:	eb1101df 	cmp	x14, x17
 a7c:	4eb1b821 	addv	s1, v1.4s
 a80:	1e26002e 	fmov	w14, s1
 a84:	54fff7e0 	b.eq	980 <main+0xe8>  // b.none
 a88:	17ffffcb 	b	9b4 <main+0x11c>
 a8c:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 a90:	91322000 	add	x0, x0, #0xc88
 a94:	97ffff2b 	bl	740 <printf@plt>
 a98:	2a1f03e0 	mov	w0, wzr
 a9c:	a8c17bfd 	ldp	x29, x30, [sp], #16
 aa0:	d65f03c0 	ret

Disassembly of section .fini:
// weighted_diff ring

/tmp/bench/v4/weighted_diff/ring:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 94c:	910003fd 	mov	x29, sp
 950:	4f000460 	movi	v0.4s, #0x3
 954:	2a1f03ea 	mov	w10, wzr
 958:	5280800b 	mov	w11, #0x400                 	// #1024
 95c:	14000006 	b	974 <main+0xdc>
 960:	0b01142c 	add	w12, w1, w1, lsl #5
 964:	1100054a 	add	w10, w10, #0x1
 968:	7110015f 	cmp	w10, #0x400
 96c:	0b0c01c1 	add	w1, w14, w12
 970:	540008e0 	b.eq	a8c <main+0x1f4>  // b.none
 974:	aa1f03ed 	mov	x13, xzr
 978:	2a1f03ee 	mov	w14, wzr
 97c:	14000004 	b	98c <main+0xf4>
 980:	f110019f 	cmp	x12, #0x400
 984:	aa0c03ed 	mov	x13, x12
 988:	54fffec0 	b.eq	960 <main+0xc8>  // b.none
 98c:	0b0d002c 	add	w12, w1, w13
 990:	1200258f 	and	w15, w12, #0x3ff
 994:	4b0d016c 	sub	w12, w11, w13
 998:	4b0f0170 	sub	w16, w11, w15
 99c:	6b10019f 	cmp	w12, w16
 9a0:	1a903191 	csel	w17, w12, w16, cc	// cc = lo, ul, last
 9a4:	7100223f 	cmp	w17, #0x8
 9a8:	8b1101ac 	add	x12, x13, x17
 9ac:	54000222 	b.cs	9f0 <main+0x158>  // b.hs, b.nlast
 9b0:	aa0d03f0 	mov	x16, x13
 9b4:	0b1001f1 	add	w17, w15, w16
 9b8:	8b10090f 	add	x15, x8, x16, lsl #2
 9bc:	cb100190 	sub	x16, x12, x16
 9c0:	4b0d022d 	sub	w13, w17, w13
 9c4:	b84045f1 	ldr	w17, [x15], #4
 9c8:	b86d5932 	ldr	w18, [x9, w13, uxtw #2]
 9cc:	110005ad 	add	w13, w13, #0x1
 9d0:	4b110240 	sub	w0, w18, w17
 9d4:	6b120231 	subs	w17, w17, w18
 9d8:	0b000400 	add	w0, w0, w0, lsl #1
 9dc:	1a808231 	csel	w17, w17, w0, hi	// hi = pmore
 9e0:	f1000610 	subs	x16, x16, #0x1
 9e4:	0b0e022e 	add	w14, w17, w14
 9e8:	54fffee1 	b.ne	9c4 <main+0x12c>  // b.any
 9ec:	17ffffe5 	b	980 <main+0xe8>
 9f0:	d1000630 	sub	x16, x17, #0x1
 9f4:	2b1001ff 	cmn	w15, w16
 9f8:	54fffdc2 	b.cs	9b0 <main+0x118>  // b.hs, b.nlast
 9fc:	d360fe10 	lsr	x16, x16, #32
 a00:	b5fffd90 	cbnz	x16, 9b0 <main+0x118>
 a04:	6f00e401 	movi	v1.2d, #0x0
 a08:	6f00e402 	movi	v2.2d, #0x0
 a0c:	8b0d0912 	add	x18, x8, x13, lsl #2
 a10:	2a0f03e2 	mov	w2, w15
 a14:	91004252 	add	x18, x18, #0x10
 a18:	4e041dc1 	mov	v1.s[0], w14
 a1c:	927d1e2e 	and	x14, x17, #0x7f8
 a20:	8b0e01b0 	add	x16, x13, x14
 a24:	aa0e03e0 	mov	x0, x14
 a28:	8b224923 	add	x3, x9, w2, uxtw #2
 a2c:	ad7f9243 	ldp	q3, q4, [x18, #-16]
 a30:	f1002000 	subs	x0, x0, #0x8
 a34:	11002042 	add	w2, w2, #0x8
 a38:	91008252 	add	x18, x18, #0x20
 a3c:	ad401865 	ldp	q5, q6, [x3]
 a40:	6ea384a7 	sub	v7.4s, v5.4s, v3.4s
 a44:	6ea484d0 	sub	v16.4s, v6.4s, v4.4s
 a48:	6ea58471 	sub	v17.4s, v3.4s, v5.4s
 a4c:	6ea68492 	sub	v18.4s, v4.4s, v6.4s
 a50:	6ea53463 	cmhi	v3.4s, v3.4s, v5.4s
 a54:	6ea63484 	cmhi	v4.4s, v4.4s, v6.4s
 a58:	4ea09ce7 	mul	v7.4s, v7.4s, v0.4s
 a5c:	4ea09e10 	mul	v16.4s, v16.4s, v0.4s
 a60:	6e671e23 	bsl	v3.16b, v17.16b, v7.16b
 a64:	6e701e44 	bsl	v4.16b, v18.16b, v16.16b
 a68:	4ea18461 	add	v1.4s, v3.4s, v1.4s
 a6c:	4ea28482 	add	v2.4s, v4.4s, v2.4s
 a70:	54fffdc1 	b.ne	a28 <main+0x190>  // b.any
 a74:	4ea18441 	add	v1.4s, v2.4s, v1.4s
 a78:	eb1101df 	cmp	x14, x17
 a7c:	4eb1b821 	addv	s1, v1.4s
 a80:	1e26002e 	fmov	w14, s1
 a84:	54fff7e0 	b.eq	980 <main+0xe8>  // b.none
 a88:	17ffffcb 	b	9b4 <main+0x11c>
 a8c:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 a90:	91322000 	add	x0, x0, #0xc88
 a94:	97ffff2b 	bl	740 <printf@plt>
 a98:	2a1f03e0 	mov	w0, wzr
 a9c:	a8c17bfd 	ldp	x29, x30, [sp], #16
 aa0:	d65f03c0 	ret

Disassembly of section .fini:
// weighted_diff gcc3

/tmp/bench/v4/weighted_diff/gcc3:     file format elf64-littleaarch64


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
 798:	3dc2f887 	ldr	q7, [x4, #3040]
 79c:	90000004 	adrp	x4, 0 <__abi_tag-0x278>
 7a0:	4f000496 	movi	v22.4s, #0x4
 7a4:	b000010a 	adrp	x10, 21000 <b+0xf90>
 7a8:	4f0104b5 	movi	v21.4s, #0x25
 7ac:	9000010b 	adrp	x11, 20000 <exit@GLIBC_2.17>
 7b0:	4e040c46 	dup	v6.4s, w2
 7b4:	9101c143 	add	x3, x10, #0x70
 7b8:	4f070774 	movi	v20.4s, #0xfb
 7bc:	d2800000 	mov	x0, #0x0                   	// #0
 7c0:	4f0107b3 	movi	v19.4s, #0x3d
 7c4:	3dc2fc85 	ldr	q5, [x4, #3056]
 7c8:	4f070632 	movi	v18.4s, #0xf1
 7cc:	3dc2f424 	ldr	q4, [x1, #3024]
 7d0:	9101c161 	add	x1, x11, #0x70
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
 828:	9101c16b 	add	x11, x11, #0x70
 82c:	52808004 	mov	w4, #0x400                 	// #1024
 830:	9101c141 	add	x1, x10, #0x70
 834:	2a0203e5 	mov	w5, w2
 838:	91400429 	add	x9, x1, #0x1, lsl #12
 83c:	52800000 	mov	w0, #0x0                   	// #0
 840:	924024a3 	and	x3, x5, #0x3ff
 844:	b8404428 	ldr	w8, [x1], #4
 848:	110004a5 	add	w5, w5, #0x1
 84c:	0b080006 	add	w6, w0, w8
 850:	b8637967 	ldr	w7, [x11, x3, lsl #2]
 854:	4b0800e3 	sub	w3, w7, w8
 858:	6b07011f 	cmp	w8, w7
 85c:	4b0700c6 	sub	w6, w6, w7
 860:	0b030463 	add	w3, w3, w3, lsl #1
 864:	0b030000 	add	w0, w0, w3
 868:	1a8080c0 	csel	w0, w6, w0, hi	// hi = pmore
 86c:	eb09003f 	cmp	x1, x9
 870:	54fffe81 	b.ne	840 <main+0xc0>  // b.any
 874:	0b021442 	add	w2, w2, w2, lsl #5
 878:	71000484 	subs	w4, w4, #0x1
 87c:	0b000042 	add	w2, w2, w0
 880:	54fffd81 	b.ne	830 <main+0xb0>  // b.any
 884:	90000001 	adrp	x1, 0 <__abi_tag-0x278>
 888:	52800040 	mov	w0, #0x2                   	// #2
 88c:	912f2021 	add	x1, x1, #0xbc8
 890:	97ffffa4 	bl	720 <__printf_chk@plt>
 894:	52800000 	mov	w0, #0x0                   	// #0
 898:	a8c17bfd 	ldp	x29, x30, [sp], #16
 89c:	d65f03c0 	ret

Disassembly of section .fini:
// weighted_diff clang3

/tmp/bench/v4/weighted_diff/clang3:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	4f000460 	movi	v0.4s, #0x3
 94c:	2a1f03ea 	mov	w10, wzr
 950:	14000006 	b	968 <main+0xd0>
 954:	0b01142c 	add	w12, w1, w1, lsl #5
 958:	1100054a 	add	w10, w10, #0x1
 95c:	7110015f 	cmp	w10, #0x400
 960:	0b0c0161 	add	w1, w11, w12
 964:	540005a0 	b.eq	a18 <main+0x180>  // b.none
 968:	7200243f 	tst	w1, #0x3ff
 96c:	54000220 	b.eq	9b0 <main+0x118>  // b.none
 970:	aa1f03ec 	mov	x12, xzr
 974:	2a1f03eb 	mov	w11, wzr
 978:	2a0103ed 	mov	w13, w1
 97c:	0b0c01ae 	add	w14, w13, w12
 980:	b86c790f 	ldr	w15, [x8, x12, lsl #2]
 984:	9100058c 	add	x12, x12, #0x1
 988:	120025ce 	and	w14, w14, #0x3ff
 98c:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 990:	4b0f01d0 	sub	w16, w14, w15
 994:	6b0e01ee 	subs	w14, w15, w14
 998:	0b100610 	add	w16, w16, w16, lsl #1
 99c:	1a9081ce 	csel	w14, w14, w16, hi	// hi = pmore
 9a0:	f110019f 	cmp	x12, #0x400
 9a4:	0b0b01cb 	add	w11, w14, w11
 9a8:	54fffea1 	b.ne	97c <main+0xe4>  // b.any
 9ac:	17ffffea 	b	954 <main+0xbc>
 9b0:	6f00e401 	movi	v1.2d, #0x0
 9b4:	6f00e402 	movi	v2.2d, #0x0
 9b8:	aa1f03eb 	mov	x11, xzr
 9bc:	8b0b010c 	add	x12, x8, x11
 9c0:	8b0b012d 	add	x13, x9, x11
 9c4:	9100816b 	add	x11, x11, #0x20
 9c8:	ad401183 	ldp	q3, q4, [x12]
 9cc:	f140057f 	cmp	x11, #0x1, lsl #12
 9d0:	ad4019a5 	ldp	q5, q6, [x13]
 9d4:	6ea384a7 	sub	v7.4s, v5.4s, v3.4s
 9d8:	6ea484d0 	sub	v16.4s, v6.4s, v4.4s
 9dc:	6ea58471 	sub	v17.4s, v3.4s, v5.4s
 9e0:	6ea68492 	sub	v18.4s, v4.4s, v6.4s
 9e4:	6ea53463 	cmhi	v3.4s, v3.4s, v5.4s
 9e8:	6ea63484 	cmhi	v4.4s, v4.4s, v6.4s
 9ec:	4ea09ce7 	mul	v7.4s, v7.4s, v0.4s
 9f0:	4ea09e10 	mul	v16.4s, v16.4s, v0.4s
 9f4:	6e671e23 	bsl	v3.16b, v17.16b, v7.16b
 9f8:	6e701e44 	bsl	v4.16b, v18.16b, v16.16b
 9fc:	4ea18461 	add	v1.4s, v3.4s, v1.4s
 a00:	4ea28482 	add	v2.4s, v4.4s, v2.4s
 a04:	54fffdc1 	b.ne	9bc <main+0x124>  // b.any
 a08:	4ea18441 	add	v1.4s, v2.4s, v1.4s
 a0c:	4eb1b821 	addv	s1, v1.4s
 a10:	1e26002b 	fmov	w11, s1
 a14:	17ffffd0 	b	954 <main+0xbc>
 a18:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 a1c:	910003fd 	mov	x29, sp
 a20:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 a24:	91307000 	add	x0, x0, #0xc1c
 a28:	97ffff46 	bl	740 <printf@plt>
 a2c:	2a1f03e0 	mov	w0, wzr
 a30:	a8c17bfd 	ldp	x29, x30, [sp], #16
 a34:	d65f03c0 	ret

Disassembly of section .fini:
// stencil gcc

/tmp/bench/v4/stencil/gcc:     file format elf64-littleaarch64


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
 798:	3dc2f887 	ldr	q7, [x4, #3040]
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
 7c4:	3dc2fc85 	ldr	q5, [x4, #3056]
 7c8:	4f070632 	movi	v18.4s, #0xf1
 7cc:	3dc2f424 	ldr	q4, [x1, #3024]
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
 894:	912f2021 	add	x1, x1, #0xbc8
 898:	97ffffa2 	bl	720 <__printf_chk@plt>
 89c:	52800000 	mov	w0, #0x0                   	// #0
 8a0:	a8c17bfd 	ldp	x29, x30, [sp], #16
 8a4:	d65f03c0 	ret

Disassembly of section .fini:
// stencil clang

/tmp/bench/v4/stencil/clang:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	2a1f03ea 	mov	w10, wzr
 94c:	aa1f03ec 	mov	x12, xzr
 950:	2a1f03eb 	mov	w11, wzr
 954:	2a0103ed 	mov	w13, w1
 958:	0b0c01ae 	add	w14, w13, w12
 95c:	510005cf 	sub	w15, w14, #0x1
 960:	120025d0 	and	w16, w14, #0x3ff
 964:	110005ce 	add	w14, w14, #0x1
 968:	120025ef 	and	w15, w15, #0x3ff
 96c:	b8705930 	ldr	w16, [x9, w16, uxtw #2]
 970:	120025ce 	and	w14, w14, #0x3ff
 974:	b86f592f 	ldr	w15, [x9, w15, uxtw #2]
 978:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 97c:	0b1005ef 	add	w15, w15, w16, lsl #1
 980:	b86c7910 	ldr	w16, [x8, x12, lsl #2]
 984:	9100058c 	add	x12, x12, #0x1
 988:	f110019f 	cmp	x12, #0x400
 98c:	0b0e01ee 	add	w14, w15, w14
 990:	1b102dcb 	madd	w11, w14, w16, w11
 994:	54fffe21 	b.ne	958 <main+0xc0>  // b.any
 998:	0b0d15ac 	add	w12, w13, w13, lsl #5
 99c:	1100054a 	add	w10, w10, #0x1
 9a0:	7110015f 	cmp	w10, #0x400
 9a4:	0b0c0161 	add	w1, w11, w12
 9a8:	54fffd21 	b.ne	94c <main+0xb4>  // b.any
 9ac:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 9b0:	910003fd 	mov	x29, sp
 9b4:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 9b8:	912ec000 	add	x0, x0, #0xbb0
 9bc:	97ffff61 	bl	740 <printf@plt>
 9c0:	2a1f03e0 	mov	w0, wzr
 9c4:	a8c17bfd 	ldp	x29, x30, [sp], #16
 9c8:	d65f03c0 	ret

Disassembly of section .fini:
// stencil none

/tmp/bench/v4/stencil/none:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	2a1f03ea 	mov	w10, wzr
 94c:	aa1f03ec 	mov	x12, xzr
 950:	2a1f03eb 	mov	w11, wzr
 954:	2a0103ed 	mov	w13, w1
 958:	0b0c01ae 	add	w14, w13, w12
 95c:	510005cf 	sub	w15, w14, #0x1
 960:	120025d0 	and	w16, w14, #0x3ff
 964:	110005ce 	add	w14, w14, #0x1
 968:	120025ef 	and	w15, w15, #0x3ff
 96c:	b8705930 	ldr	w16, [x9, w16, uxtw #2]
 970:	120025ce 	and	w14, w14, #0x3ff
 974:	b86f592f 	ldr	w15, [x9, w15, uxtw #2]
 978:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 97c:	0b1005ef 	add	w15, w15, w16, lsl #1
 980:	b86c7910 	ldr	w16, [x8, x12, lsl #2]
 984:	9100058c 	add	x12, x12, #0x1
 988:	f110019f 	cmp	x12, #0x400
 98c:	0b0e01ee 	add	w14, w15, w14
 990:	1b102dcb 	madd	w11, w14, w16, w11
 994:	54fffe21 	b.ne	958 <main+0xc0>  // b.any
 998:	0b0d15ac 	add	w12, w13, w13, lsl #5
 99c:	1100054a 	add	w10, w10, #0x1
 9a0:	7110015f 	cmp	w10, #0x400
 9a4:	0b0c0161 	add	w1, w11, w12
 9a8:	54fffd21 	b.ne	94c <main+0xb4>  // b.any
 9ac:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 9b0:	910003fd 	mov	x29, sp
 9b4:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 9b8:	912ec000 	add	x0, x0, #0xbb0
 9bc:	97ffff61 	bl	740 <printf@plt>
 9c0:	2a1f03e0 	mov	w0, wzr
 9c4:	a8c17bfd 	ldp	x29, x30, [sp], #16
 9c8:	d65f03c0 	ret

Disassembly of section .fini:
// stencil v3

/tmp/bench/v4/stencil/v3:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	2a1f03ea 	mov	w10, wzr
 94c:	aa1f03ec 	mov	x12, xzr
 950:	2a1f03eb 	mov	w11, wzr
 954:	2a0103ed 	mov	w13, w1
 958:	0b0c01ae 	add	w14, w13, w12
 95c:	510005cf 	sub	w15, w14, #0x1
 960:	120025d0 	and	w16, w14, #0x3ff
 964:	110005ce 	add	w14, w14, #0x1
 968:	120025ef 	and	w15, w15, #0x3ff
 96c:	b8705930 	ldr	w16, [x9, w16, uxtw #2]
 970:	120025ce 	and	w14, w14, #0x3ff
 974:	b86f592f 	ldr	w15, [x9, w15, uxtw #2]
 978:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 97c:	0b1005ef 	add	w15, w15, w16, lsl #1
 980:	b86c7910 	ldr	w16, [x8, x12, lsl #2]
 984:	9100058c 	add	x12, x12, #0x1
 988:	f110019f 	cmp	x12, #0x400
 98c:	0b0e01ee 	add	w14, w15, w14
 990:	1b102dcb 	madd	w11, w14, w16, w11
 994:	54fffe21 	b.ne	958 <main+0xc0>  // b.any
 998:	0b0d15ac 	add	w12, w13, w13, lsl #5
 99c:	1100054a 	add	w10, w10, #0x1
 9a0:	7110015f 	cmp	w10, #0x400
 9a4:	0b0c0161 	add	w1, w11, w12
 9a8:	54fffd21 	b.ne	94c <main+0xb4>  // b.any
 9ac:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 9b0:	910003fd 	mov	x29, sp
 9b4:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 9b8:	912ec000 	add	x0, x0, #0xbb0
 9bc:	97ffff61 	bl	740 <printf@plt>
 9c0:	2a1f03e0 	mov	w0, wzr
 9c4:	a8c17bfd 	ldp	x29, x30, [sp], #16
 9c8:	d65f03c0 	ret

Disassembly of section .fini:
// stencil all

/tmp/bench/v4/stencil/all:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
 94c:	a9014ff4 	stp	x20, x19, [sp, #16]
 950:	910003fd 	mov	x29, sp
 954:	2a1f03ea 	mov	w10, wzr
 958:	5280800b 	mov	w11, #0x400                 	// #1024
 95c:	14000006 	b	974 <main+0xdc>
 960:	0b01142c 	add	w12, w1, w1, lsl #5
 964:	1100054a 	add	w10, w10, #0x1
 968:	7110015f 	cmp	w10, #0x400
 96c:	0b0c01c1 	add	w1, w14, w12
 970:	54000c20 	b.eq	af4 <main+0x25c>  // b.none
 974:	aa1f03ed 	mov	x13, xzr
 978:	2a1f03ee 	mov	w14, wzr
 97c:	14000004 	b	98c <main+0xf4>
 980:	f110019f 	cmp	x12, #0x400
 984:	aa0c03ed 	mov	x13, x12
 988:	54fffec0 	b.eq	960 <main+0xc8>  // b.none
 98c:	0b0d002c 	add	w12, w1, w13
 990:	4b0d0171 	sub	w17, w11, w13
 994:	5100058f 	sub	w15, w12, #0x1
 998:	12002590 	and	w16, w12, #0x3ff
 99c:	1100058c 	add	w12, w12, #0x1
 9a0:	120025ef 	and	w15, w15, #0x3ff
 9a4:	4b100160 	sub	w0, w11, w16
 9a8:	4b0f0172 	sub	w18, w11, w15
 9ac:	6b12023f 	cmp	w17, w18
 9b0:	1a923232 	csel	w18, w17, w18, cc	// cc = lo, ul, last
 9b4:	12002591 	and	w17, w12, #0x3ff
 9b8:	6b00025f 	cmp	w18, w0
 9bc:	1a80324c 	csel	w12, w18, w0, cc	// cc = lo, ul, last
 9c0:	4b110172 	sub	w18, w11, w17
 9c4:	6b12019f 	cmp	w12, w18
 9c8:	1a923180 	csel	w0, w12, w18, cc	// cc = lo, ul, last
 9cc:	7100201f 	cmp	w0, #0x8
 9d0:	8b0001ac 	add	x12, x13, x0
 9d4:	540002e2 	b.cs	a30 <main+0x198>  // b.hs, b.nlast
 9d8:	aa0d03f2 	mov	x18, x13
 9dc:	0b120231 	add	w17, w17, w18
 9e0:	0b120200 	add	w0, w16, w18
 9e4:	0b1201e2 	add	w2, w15, w18
 9e8:	8b12090f 	add	x15, x8, x18, lsl #2
 9ec:	4b0d0230 	sub	w16, w17, w13
 9f0:	4b0d0011 	sub	w17, w0, w13
 9f4:	4b0d004d 	sub	w13, w2, w13
 9f8:	cb120192 	sub	x18, x12, x18
 9fc:	b86d5920 	ldr	w0, [x9, w13, uxtw #2]
 a00:	b8715922 	ldr	w2, [x9, w17, uxtw #2]
 a04:	f1000652 	subs	x18, x18, #0x1
 a08:	b84045e3 	ldr	w3, [x15], #4
 a0c:	11000631 	add	w17, w17, #0x1
 a10:	0b020400 	add	w0, w0, w2, lsl #1
 a14:	b8705922 	ldr	w2, [x9, w16, uxtw #2]
 a18:	11000610 	add	w16, w16, #0x1
 a1c:	110005ad 	add	w13, w13, #0x1
 a20:	0b020000 	add	w0, w0, w2
 a24:	1b03380e 	madd	w14, w0, w3, w14
 a28:	54fffea1 	b.ne	9fc <main+0x164>  // b.any
 a2c:	17ffffd5 	b	980 <main+0xe8>
 a30:	d1000412 	sub	x18, x0, #0x1
 a34:	2b1201ff 	cmn	w15, w18
 a38:	1a9f37e2 	cset	w2, cs	// cs = hs, nlast
 a3c:	2b12021f 	cmn	w16, w18
 a40:	1a9f37e3 	cset	w3, cs	// cs = hs, nlast
 a44:	2b12023f 	cmn	w17, w18
 a48:	54fffc82 	b.cs	9d8 <main+0x140>  // b.hs, b.nlast
 a4c:	3707fc62 	tbnz	w2, #0, 9d8 <main+0x140>
 a50:	3707fc43 	tbnz	w3, #0, 9d8 <main+0x140>
 a54:	d360fe52 	lsr	x18, x18, #32
 a58:	b5fffc12 	cbnz	x18, 9d8 <main+0x140>
 a5c:	6f00e400 	movi	v0.2d, #0x0
 a60:	6f00e401 	movi	v1.2d, #0x0
 a64:	8b0d0902 	add	x2, x8, x13, lsl #2
 a68:	2a0f03e4 	mov	w4, w15
 a6c:	2a1003e5 	mov	w5, w16
 a70:	2a1103e6 	mov	w6, w17
 a74:	91004042 	add	x2, x2, #0x10
 a78:	4e041dc0 	mov	v0.s[0], w14
 a7c:	927d1c0e 	and	x14, x0, #0x7f8
 a80:	8b0e01b2 	add	x18, x13, x14
 a84:	aa0e03e3 	mov	x3, x14
 a88:	8b244927 	add	x7, x9, w4, uxtw #2
 a8c:	8b254933 	add	x19, x9, w5, uxtw #2
 a90:	8b264934 	add	x20, x9, w6, uxtw #2
 a94:	110020c6 	add	w6, w6, #0x8
 a98:	f1002063 	subs	x3, x3, #0x8
 a9c:	110020a5 	add	w5, w5, #0x8
 aa0:	ad400ce2 	ldp	q2, q3, [x7]
 aa4:	11002084 	add	w4, w4, #0x8
 aa8:	ad401664 	ldp	q4, q5, [x19]
 aac:	ad401e86 	ldp	q6, q7, [x20]
 ab0:	4ea48484 	add	v4.4s, v4.4s, v4.4s
 ab4:	4ea584a5 	add	v5.4s, v5.4s, v5.4s
 ab8:	4ea68442 	add	v2.4s, v2.4s, v6.4s
 abc:	4ea78463 	add	v3.4s, v3.4s, v7.4s
 ac0:	4ea28482 	add	v2.4s, v4.4s, v2.4s
 ac4:	4ea384a3 	add	v3.4s, v5.4s, v3.4s
 ac8:	ad7f9444 	ldp	q4, q5, [x2, #-16]
 acc:	91008042 	add	x2, x2, #0x20
 ad0:	4ea49440 	mla	v0.4s, v2.4s, v4.4s
 ad4:	4ea59461 	mla	v1.4s, v3.4s, v5.4s
 ad8:	54fffd81 	b.ne	a88 <main+0x1f0>  // b.any
 adc:	4ea08420 	add	v0.4s, v1.4s, v0.4s
 ae0:	eb0001df 	cmp	x14, x0
 ae4:	4eb1b800 	addv	s0, v0.4s
 ae8:	1e26000e 	fmov	w14, s0
 aec:	54fff4a0 	b.eq	980 <main+0xe8>  // b.none
 af0:	17ffffbb 	b	9dc <main+0x144>
 af4:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 af8:	9133d000 	add	x0, x0, #0xcf4
 afc:	97ffff11 	bl	740 <printf@plt>
 b00:	2a1f03e0 	mov	w0, wzr
 b04:	a9414ff4 	ldp	x20, x19, [sp, #16]
 b08:	a8c27bfd 	ldp	x29, x30, [sp], #32
 b0c:	d65f03c0 	ret

Disassembly of section .fini:
// stencil stencil

/tmp/bench/v4/stencil/stencil:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
 94c:	a9014ff4 	stp	x20, x19, [sp, #16]
 950:	910003fd 	mov	x29, sp
 954:	2a1f03ea 	mov	w10, wzr
 958:	5280800b 	mov	w11, #0x400                 	// #1024
 95c:	14000006 	b	974 <main+0xdc>
 960:	0b01142c 	add	w12, w1, w1, lsl #5
 964:	1100054a 	add	w10, w10, #0x1
 968:	7110015f 	cmp	w10, #0x400
 96c:	0b0c01c1 	add	w1, w14, w12
 970:	54000c20 	b.eq	af4 <main+0x25c>  // b.none
 974:	aa1f03ed 	mov	x13, xzr
 978:	2a1f03ee 	mov	w14, wzr
 97c:	14000004 	b	98c <main+0xf4>
 980:	f110019f 	cmp	x12, #0x400
 984:	aa0c03ed 	mov	x13, x12
 988:	54fffec0 	b.eq	960 <main+0xc8>  // b.none
 98c:	0b0d002c 	add	w12, w1, w13
 990:	4b0d0171 	sub	w17, w11, w13
 994:	5100058f 	sub	w15, w12, #0x1
 998:	12002590 	and	w16, w12, #0x3ff
 99c:	1100058c 	add	w12, w12, #0x1
 9a0:	120025ef 	and	w15, w15, #0x3ff
 9a4:	4b100160 	sub	w0, w11, w16
 9a8:	4b0f0172 	sub	w18, w11, w15
 9ac:	6b12023f 	cmp	w17, w18
 9b0:	1a923232 	csel	w18, w17, w18, cc	// cc = lo, ul, last
 9b4:	12002591 	and	w17, w12, #0x3ff
 9b8:	6b00025f 	cmp	w18, w0
 9bc:	1a80324c 	csel	w12, w18, w0, cc	// cc = lo, ul, last
 9c0:	4b110172 	sub	w18, w11, w17
 9c4:	6b12019f 	cmp	w12, w18
 9c8:	1a923180 	csel	w0, w12, w18, cc	// cc = lo, ul, last
 9cc:	7100201f 	cmp	w0, #0x8
 9d0:	8b0001ac 	add	x12, x13, x0
 9d4:	540002e2 	b.cs	a30 <main+0x198>  // b.hs, b.nlast
 9d8:	aa0d03f2 	mov	x18, x13
 9dc:	0b120231 	add	w17, w17, w18
 9e0:	0b120200 	add	w0, w16, w18
 9e4:	0b1201e2 	add	w2, w15, w18
 9e8:	8b12090f 	add	x15, x8, x18, lsl #2
 9ec:	4b0d0230 	sub	w16, w17, w13
 9f0:	4b0d0011 	sub	w17, w0, w13
 9f4:	4b0d004d 	sub	w13, w2, w13
 9f8:	cb120192 	sub	x18, x12, x18
 9fc:	b86d5920 	ldr	w0, [x9, w13, uxtw #2]
 a00:	b8715922 	ldr	w2, [x9, w17, uxtw #2]
 a04:	f1000652 	subs	x18, x18, #0x1
 a08:	b84045e3 	ldr	w3, [x15], #4
 a0c:	11000631 	add	w17, w17, #0x1
 a10:	0b020400 	add	w0, w0, w2, lsl #1
 a14:	b8705922 	ldr	w2, [x9, w16, uxtw #2]
 a18:	11000610 	add	w16, w16, #0x1
 a1c:	110005ad 	add	w13, w13, #0x1
 a20:	0b020000 	add	w0, w0, w2
 a24:	1b03380e 	madd	w14, w0, w3, w14
 a28:	54fffea1 	b.ne	9fc <main+0x164>  // b.any
 a2c:	17ffffd5 	b	980 <main+0xe8>
 a30:	d1000412 	sub	x18, x0, #0x1
 a34:	2b1201ff 	cmn	w15, w18
 a38:	1a9f37e2 	cset	w2, cs	// cs = hs, nlast
 a3c:	2b12021f 	cmn	w16, w18
 a40:	1a9f37e3 	cset	w3, cs	// cs = hs, nlast
 a44:	2b12023f 	cmn	w17, w18
 a48:	54fffc82 	b.cs	9d8 <main+0x140>  // b.hs, b.nlast
 a4c:	3707fc62 	tbnz	w2, #0, 9d8 <main+0x140>
 a50:	3707fc43 	tbnz	w3, #0, 9d8 <main+0x140>
 a54:	d360fe52 	lsr	x18, x18, #32
 a58:	b5fffc12 	cbnz	x18, 9d8 <main+0x140>
 a5c:	6f00e400 	movi	v0.2d, #0x0
 a60:	6f00e401 	movi	v1.2d, #0x0
 a64:	8b0d0902 	add	x2, x8, x13, lsl #2
 a68:	2a0f03e4 	mov	w4, w15
 a6c:	2a1003e5 	mov	w5, w16
 a70:	2a1103e6 	mov	w6, w17
 a74:	91004042 	add	x2, x2, #0x10
 a78:	4e041dc0 	mov	v0.s[0], w14
 a7c:	927d1c0e 	and	x14, x0, #0x7f8
 a80:	8b0e01b2 	add	x18, x13, x14
 a84:	aa0e03e3 	mov	x3, x14
 a88:	8b244927 	add	x7, x9, w4, uxtw #2
 a8c:	8b254933 	add	x19, x9, w5, uxtw #2
 a90:	8b264934 	add	x20, x9, w6, uxtw #2
 a94:	110020c6 	add	w6, w6, #0x8
 a98:	f1002063 	subs	x3, x3, #0x8
 a9c:	110020a5 	add	w5, w5, #0x8
 aa0:	ad400ce2 	ldp	q2, q3, [x7]
 aa4:	11002084 	add	w4, w4, #0x8
 aa8:	ad401664 	ldp	q4, q5, [x19]
 aac:	ad401e86 	ldp	q6, q7, [x20]
 ab0:	4ea48484 	add	v4.4s, v4.4s, v4.4s
 ab4:	4ea584a5 	add	v5.4s, v5.4s, v5.4s
 ab8:	4ea68442 	add	v2.4s, v2.4s, v6.4s
 abc:	4ea78463 	add	v3.4s, v3.4s, v7.4s
 ac0:	4ea28482 	add	v2.4s, v4.4s, v2.4s
 ac4:	4ea384a3 	add	v3.4s, v5.4s, v3.4s
 ac8:	ad7f9444 	ldp	q4, q5, [x2, #-16]
 acc:	91008042 	add	x2, x2, #0x20
 ad0:	4ea49440 	mla	v0.4s, v2.4s, v4.4s
 ad4:	4ea59461 	mla	v1.4s, v3.4s, v5.4s
 ad8:	54fffd81 	b.ne	a88 <main+0x1f0>  // b.any
 adc:	4ea08420 	add	v0.4s, v1.4s, v0.4s
 ae0:	eb0001df 	cmp	x14, x0
 ae4:	4eb1b800 	addv	s0, v0.4s
 ae8:	1e26000e 	fmov	w14, s0
 aec:	54fff4a0 	b.eq	980 <main+0xe8>  // b.none
 af0:	17ffffbb 	b	9dc <main+0x144>
 af4:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 af8:	9133d000 	add	x0, x0, #0xcf4
 afc:	97ffff11 	bl	740 <printf@plt>
 b00:	2a1f03e0 	mov	w0, wzr
 b04:	a9414ff4 	ldp	x20, x19, [sp, #16]
 b08:	a8c27bfd 	ldp	x29, x30, [sp], #32
 b0c:	d65f03c0 	ret

Disassembly of section .fini:
// stencil gcc3

/tmp/bench/v4/stencil/gcc3:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000780 <main>:
 780:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 784:	90000100 	adrp	x0, 20000 <exit@GLIBC_2.17>
 788:	90000005 	adrp	x5, 0 <__abi_tag-0x278>
 78c:	910003fd 	mov	x29, sp
 790:	b9405002 	ldr	w2, [x0, #80]
 794:	90000001 	adrp	x1, 0 <__abi_tag-0x278>
 798:	3dc328a7 	ldr	q7, [x5, #3232]
 79c:	90000005 	adrp	x5, 0 <__abi_tag-0x278>
 7a0:	4f000496 	movi	v22.4s, #0x4
 7a4:	b0000108 	adrp	x8, 21000 <b+0xf90>
 7a8:	4f0104b5 	movi	v21.4s, #0x25
 7ac:	90000100 	adrp	x0, 20000 <exit@GLIBC_2.17>
 7b0:	4e040c46 	dup	v6.4s, w2
 7b4:	9101c104 	add	x4, x8, #0x70
 7b8:	4f070774 	movi	v20.4s, #0xfb
 7bc:	9101c003 	add	x3, x0, #0x70
 7c0:	4f0107b3 	movi	v19.4s, #0x3d
 7c4:	3dc32ca5 	ldr	q5, [x5, #3248]
 7c8:	4f070632 	movi	v18.4s, #0xf1
 7cc:	3dc32424 	ldr	q4, [x1, #3216]
 7d0:	d2800001 	mov	x1, #0x0                   	// #0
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
 814:	3ca16881 	str	q1, [x4, x1]
 818:	3ca16860 	str	q0, [x3, x1]
 81c:	91004021 	add	x1, x1, #0x10
 820:	f140043f 	cmp	x1, #0x1, lsl #12
 824:	54fffd81 	b.ne	7d4 <main+0x54>  // b.any
 828:	4f000498 	movi	v24.4s, #0x4
 82c:	9101c000 	add	x0, x0, #0x70
 830:	4f00c467 	movi	v7.4s, #0x3, msl #8
 834:	52808006 	mov	w6, #0x400                 	// #1024
 838:	4f000437 	movi	v23.4s, #0x1
 83c:	d503201f 	nop
 840:	90000001 	adrp	x1, 0 <__abi_tag-0x278>
 844:	9101c105 	add	x5, x8, #0x70
 848:	4f000401 	movi	v1.4s, #0x0
 84c:	914004a7 	add	x7, x5, #0x1, lsl #12
 850:	3dc32425 	ldr	q5, [x1, #3216]
 854:	4ea51ca0 	mov	v0.16b, v5.16b
 858:	3cc104b0 	ldr	q16, [x5], #16
 85c:	4eb884a5 	add	v5.4s, v5.4s, v24.4s
 860:	4ea084c0 	add	v0.4s, v6.4s, v0.4s
 864:	4e271c00 	and	v0.16b, v0.16b, v7.16b
 868:	9e660001 	fmov	x1, d0
 86c:	0e0c3c03 	mov	w3, v0.s[1]
 870:	4ea78404 	add	v4.4s, v0.4s, v7.4s
 874:	0e143c0d 	mov	w13, v0.s[2]
 878:	4eb78403 	add	v3.4s, v0.4s, v23.4s
 87c:	bc615802 	ldr	s2, [x0, w1, uxtw #2]
 880:	0e1c3c01 	mov	w1, v0.s[3]
 884:	4e271c80 	and	v0.16b, v4.16b, v7.16b
 888:	bc635816 	ldr	s22, [x0, w3, uxtw #2]
 88c:	4e271c63 	and	v3.16b, v3.16b, v7.16b
 890:	bc6d5813 	ldr	s19, [x0, w13, uxtw #2]
 894:	6e0c06c2 	mov	v2.s[1], v22.s[0]
 898:	9e660003 	fmov	x3, d0
 89c:	0e0c3c0c 	mov	w12, v0.s[1]
 8a0:	0e143c0a 	mov	w10, v0.s[2]
 8a4:	0e1c3c04 	mov	w4, v0.s[3]
 8a8:	0e0c3c6b 	mov	w11, v3.s[1]
 8ac:	0e143c69 	mov	w9, v3.s[2]
 8b0:	6e140662 	mov	v2.s[2], v19.s[0]
 8b4:	bc635804 	ldr	s4, [x0, w3, uxtw #2]
 8b8:	9e660063 	fmov	x3, d3
 8bc:	bc6c5812 	ldr	s18, [x0, w12, uxtw #2]
 8c0:	bc6a5815 	ldr	s21, [x0, w10, uxtw #2]
 8c4:	bc6b5811 	ldr	s17, [x0, w11, uxtw #2]
 8c8:	bc635800 	ldr	s0, [x0, w3, uxtw #2]
 8cc:	0e1c3c63 	mov	w3, v3.s[3]
 8d0:	4ea41c83 	mov	v3.16b, v4.16b
 8d4:	bc695814 	ldr	s20, [x0, w9, uxtw #2]
 8d8:	bc615804 	ldr	s4, [x0, w1, uxtw #2]
 8dc:	6e0c0620 	mov	v0.s[1], v17.s[0]
 8e0:	6e0c0643 	mov	v3.s[1], v18.s[0]
 8e4:	bc635811 	ldr	s17, [x0, w3, uxtw #2]
 8e8:	6e1c0482 	mov	v2.s[3], v4.s[0]
 8ec:	bc645812 	ldr	s18, [x0, w4, uxtw #2]
 8f0:	6e140680 	mov	v0.s[2], v20.s[0]
 8f4:	6e1406a3 	mov	v3.s[2], v21.s[0]
 8f8:	4f215442 	shl	v2.4s, v2.4s, #1
 8fc:	6e1c0620 	mov	v0.s[3], v17.s[0]
 900:	6e1c0643 	mov	v3.s[3], v18.s[0]
 904:	4ea38400 	add	v0.4s, v0.4s, v3.4s
 908:	4ea28400 	add	v0.4s, v0.4s, v2.4s
 90c:	4eb09401 	mla	v1.4s, v0.4s, v16.4s
 910:	eb0500ff 	cmp	x7, x5
 914:	54fffa01 	b.ne	854 <main+0xd4>  // b.any
 918:	4eb1b820 	addv	s0, v1.4s
 91c:	0b021442 	add	w2, w2, w2, lsl #5
 920:	710004c6 	subs	w6, w6, #0x1
 924:	1e260001 	fmov	w1, s0
 928:	0b010042 	add	w2, w2, w1
 92c:	54000060 	b.eq	938 <main+0x1b8>  // b.none
 930:	4e040c46 	dup	v6.4s, w2
 934:	17ffffc3 	b	840 <main+0xc0>
 938:	90000001 	adrp	x1, 0 <__abi_tag-0x278>
 93c:	52800040 	mov	w0, #0x2                   	// #2
 940:	91322021 	add	x1, x1, #0xc88
 944:	97ffff77 	bl	720 <__printf_chk@plt>
 948:	52800000 	mov	w0, #0x0                   	// #0
 94c:	a8c17bfd 	ldp	x29, x30, [sp], #16
 950:	d65f03c0 	ret

Disassembly of section .fini:
// stencil clang3

/tmp/bench/v4/stencil/clang3:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <main>:
 898:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 89c:	529e022c 	mov	w12, #0xf011                	// #61457
 8a0:	5297f7ee 	mov	w14, #0xbfbf                	// #49087
 8a4:	b9405101 	ldr	w1, [x8, #80]
 8a8:	2a1f03ea 	mov	w10, wzr
 8ac:	aa1f03eb 	mov	x11, xzr
 8b0:	72a21fcc 	movk	w12, #0x10fe, lsl #16
 8b4:	52801e2d 	mov	w13, #0xf1                  	// #241
 8b8:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8bc:	91016108 	add	x8, x8, #0x58
 8c0:	1100f42f 	add	w15, w1, #0x3d
 8c4:	72b0518e 	movk	w14, #0x828c, lsl #16
 8c8:	11009430 	add	w16, w1, #0x25
 8cc:	52801f71 	mov	w17, #0xfb                  	// #251
 8d0:	b0000109 	adrp	x9, 21000 <__TMC_END__+0xfa8>
 8d4:	91016129 	add	x9, x9, #0x58
 8d8:	2a0103f2 	mov	w18, w1
 8dc:	2a0f03e0 	mov	w0, w15
 8e0:	2a0103e2 	mov	w2, w1
 8e4:	9bae7e44 	umull	x4, w18, w14
 8e8:	8b0b0107 	add	x7, x8, x11
 8ec:	9bae7e05 	umull	x5, w16, w14
 8f0:	9bac7c06 	umull	x6, w0, w12
 8f4:	1101e800 	add	w0, w0, #0x7a
 8f8:	9bac7c43 	umull	x3, w2, w12
 8fc:	d367fc84 	lsr	x4, x4, #39
 900:	d367fca5 	lsr	x5, x5, #39
 904:	d364fcc6 	lsr	x6, x6, #36
 908:	1b11c884 	msub	w4, w4, w17, w18
 90c:	11012a52 	add	w18, w18, #0x4a
 910:	d364fc63 	lsr	x3, x3, #36
 914:	1b11c0a5 	msub	w5, w5, w17, w16
 918:	11012a10 	add	w16, w16, #0x4a
 91c:	1b0da8c6 	msub	w6, w6, w13, w10
 920:	1101e94a 	add	w10, w10, #0x7a
 924:	1b0d8863 	msub	w3, w3, w13, w2
 928:	1101e842 	add	w2, w2, #0x7a
 92c:	290014e4 	stp	w4, w5, [x7]
 930:	8b0b0124 	add	x4, x9, x11
 934:	9100216b 	add	x11, x11, #0x8
 938:	f140057f 	cmp	x11, #0x1, lsl #12
 93c:	0b0601e5 	add	w5, w15, w6
 940:	29001483 	stp	w3, w5, [x4]
 944:	54fffd01 	b.ne	8e4 <main+0x4c>  // b.any
 948:	2a1f03ea 	mov	w10, wzr
 94c:	aa1f03ec 	mov	x12, xzr
 950:	2a1f03eb 	mov	w11, wzr
 954:	2a0103ed 	mov	w13, w1
 958:	0b0c01ae 	add	w14, w13, w12
 95c:	510005cf 	sub	w15, w14, #0x1
 960:	120025d0 	and	w16, w14, #0x3ff
 964:	110005ce 	add	w14, w14, #0x1
 968:	120025ef 	and	w15, w15, #0x3ff
 96c:	b8705930 	ldr	w16, [x9, w16, uxtw #2]
 970:	120025ce 	and	w14, w14, #0x3ff
 974:	b86f592f 	ldr	w15, [x9, w15, uxtw #2]
 978:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 97c:	0b1005ef 	add	w15, w15, w16, lsl #1
 980:	b86c7910 	ldr	w16, [x8, x12, lsl #2]
 984:	9100058c 	add	x12, x12, #0x1
 988:	f110019f 	cmp	x12, #0x400
 98c:	0b0e01ee 	add	w14, w15, w14
 990:	1b102dcb 	madd	w11, w14, w16, w11
 994:	54fffe21 	b.ne	958 <main+0xc0>  // b.any
 998:	0b0d15ac 	add	w12, w13, w13, lsl #5
 99c:	1100054a 	add	w10, w10, #0x1
 9a0:	7110015f 	cmp	w10, #0x400
 9a4:	0b0c0161 	add	w1, w11, w12
 9a8:	54fffd21 	b.ne	94c <main+0xb4>  // b.any
 9ac:	a9bf7bfd 	stp	x29, x30, [sp, #-16]!
 9b0:	910003fd 	mov	x29, sp
 9b4:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 9b8:	912ec000 	add	x0, x0, #0xbb0
 9bc:	97ffff61 	bl	740 <printf@plt>
 9c0:	2a1f03e0 	mov	w0, wzr
 9c4:	a8c17bfd 	ldp	x29, x30, [sp], #16
 9c8:	d65f03c0 	ret

Disassembly of section .fini:
// gather gcc

/tmp/bench/v4/gather/gcc:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

00000000000009a0 <window>:
 9a0:	aa0003e2 	mov	x2, x0
 9a4:	90000104 	adrp	x4, 20000 <exit@GLIBC_2.17>
 9a8:	2a0103e0 	mov	w0, w1
 9ac:	91400448 	add	x8, x2, #0x1, lsl #12
 9b0:	9101c084 	add	x4, x4, #0x70
 9b4:	d503201f 	nop
 9b8:	29401c45 	ldp	w5, w7, [x2]
 9bc:	29411843 	ldp	w3, w6, [x2, #8]
 9c0:	924024a5 	and	x5, x5, #0x3ff
 9c4:	924024e7 	and	x7, x7, #0x3ff
 9c8:	91004042 	add	x2, x2, #0x10
 9cc:	92402463 	and	x3, x3, #0x3ff
 9d0:	924024c6 	and	x6, x6, #0x3ff
 9d4:	b8657885 	ldr	w5, [x4, x5, lsl #2]
 9d8:	b8677887 	ldr	w7, [x4, x7, lsl #2]
 9dc:	b8637883 	ldr	w3, [x4, x3, lsl #2]
 9e0:	b8667881 	ldr	w1, [x4, x6, lsl #2]
 9e4:	0b0700a5 	add	w5, w5, w7
 9e8:	0b010063 	add	w3, w3, w1
 9ec:	0b050063 	add	w3, w3, w5
 9f0:	0b030000 	add	w0, w0, w3
 9f4:	eb02011f 	cmp	x8, x2
 9f8:	54fffe01 	b.ne	9b8 <window+0x18>  // b.any
 9fc:	d65f03c0 	ret

Disassembly of section .fini:
// gather clang

/tmp/bench/v4/gather/clang:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <window>:
 898:	aa1f03e8 	mov	x8, xzr
 89c:	90000109 	adrp	x9, 20000 <exit@GLIBC_2.17>
 8a0:	91016129 	add	x9, x9, #0x58
 8a4:	8b08080a 	add	x10, x0, x8, lsl #2
 8a8:	f10ff11f 	cmp	x8, #0x3fc
 8ac:	91001108 	add	x8, x8, #0x4
 8b0:	2940314b 	ldp	w11, w12, [x10]
 8b4:	2941294d 	ldp	w13, w10, [x10, #8]
 8b8:	9240256b 	and	x11, x11, #0x3ff
 8bc:	9240258c 	and	x12, x12, #0x3ff
 8c0:	924025ad 	and	x13, x13, #0x3ff
 8c4:	b86b792b 	ldr	w11, [x9, x11, lsl #2]
 8c8:	b86c792c 	ldr	w12, [x9, x12, lsl #2]
 8cc:	b86d792d 	ldr	w13, [x9, x13, lsl #2]
 8d0:	9240254a 	and	x10, x10, #0x3ff
 8d4:	0b01016b 	add	w11, w11, w1
 8d8:	b86a792a 	ldr	w10, [x9, x10, lsl #2]
 8dc:	0b0d018c 	add	w12, w12, w13
 8e0:	0b0c016b 	add	w11, w11, w12
 8e4:	0b0a0161 	add	w1, w11, w10
 8e8:	54fffde3 	b.cc	8a4 <window+0xc>  // b.lo, b.ul, b.last
 8ec:	2a0103e0 	mov	w0, w1
 8f0:	d65f03c0 	ret

Disassembly of section .fini:
// gather none

/tmp/bench/v4/gather/none:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <window>:
 898:	aa1f03e8 	mov	x8, xzr
 89c:	90000109 	adrp	x9, 20000 <exit@GLIBC_2.17>
 8a0:	91016129 	add	x9, x9, #0x58
 8a4:	8b08080a 	add	x10, x0, x8, lsl #2
 8a8:	f10ff11f 	cmp	x8, #0x3fc
 8ac:	91001108 	add	x8, x8, #0x4
 8b0:	2940314b 	ldp	w11, w12, [x10]
 8b4:	2941294d 	ldp	w13, w10, [x10, #8]
 8b8:	9240256b 	and	x11, x11, #0x3ff
 8bc:	9240258c 	and	x12, x12, #0x3ff
 8c0:	924025ad 	and	x13, x13, #0x3ff
 8c4:	b86b792b 	ldr	w11, [x9, x11, lsl #2]
 8c8:	b86c792c 	ldr	w12, [x9, x12, lsl #2]
 8cc:	b86d792d 	ldr	w13, [x9, x13, lsl #2]
 8d0:	9240254a 	and	x10, x10, #0x3ff
 8d4:	0b01016b 	add	w11, w11, w1
 8d8:	b86a792a 	ldr	w10, [x9, x10, lsl #2]
 8dc:	0b0d018c 	add	w12, w12, w13
 8e0:	0b0c016b 	add	w11, w11, w12
 8e4:	0b0a0161 	add	w1, w11, w10
 8e8:	54fffde3 	b.cc	8a4 <window+0xc>  // b.lo, b.ul, b.last
 8ec:	2a0103e0 	mov	w0, w1
 8f0:	d65f03c0 	ret

Disassembly of section .fini:
// gather v3

/tmp/bench/v4/gather/v3:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <window>:
 898:	aa1f03eb 	mov	x11, xzr
 89c:	2a1f03e8 	mov	w8, wzr
 8a0:	2a1f03e9 	mov	w9, wzr
 8a4:	2a1f03ea 	mov	w10, wzr
 8a8:	9000010c 	adrp	x12, 20000 <exit@GLIBC_2.17>
 8ac:	9101618c 	add	x12, x12, #0x58
 8b0:	8b0b080d 	add	x13, x0, x11, lsl #2
 8b4:	f10ff17f 	cmp	x11, #0x3fc
 8b8:	9100116b 	add	x11, x11, #0x4
 8bc:	29403dae 	ldp	w14, w15, [x13]
 8c0:	294135b0 	ldp	w16, w13, [x13, #8]
 8c4:	924025ce 	and	x14, x14, #0x3ff
 8c8:	924025ef 	and	x15, x15, #0x3ff
 8cc:	92402610 	and	x16, x16, #0x3ff
 8d0:	924025ad 	and	x13, x13, #0x3ff
 8d4:	b86e798e 	ldr	w14, [x12, x14, lsl #2]
 8d8:	b86f798f 	ldr	w15, [x12, x15, lsl #2]
 8dc:	b8707990 	ldr	w16, [x12, x16, lsl #2]
 8e0:	b86d798d 	ldr	w13, [x12, x13, lsl #2]
 8e4:	0b0e0021 	add	w1, w1, w14
 8e8:	0b0f0108 	add	w8, w8, w15
 8ec:	0b100129 	add	w9, w9, w16
 8f0:	0b0d014a 	add	w10, w10, w13
 8f4:	54fffde3 	b.cc	8b0 <window+0x18>  // b.lo, b.ul, b.last
 8f8:	0b080028 	add	w8, w1, w8
 8fc:	0b0a0129 	add	w9, w9, w10
 900:	0b090100 	add	w0, w8, w9
 904:	d65f03c0 	ret

Disassembly of section .fini:
// gather all

/tmp/bench/v4/gather/all:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <window>:
 898:	aa1f03eb 	mov	x11, xzr
 89c:	2a1f03e8 	mov	w8, wzr
 8a0:	2a1f03e9 	mov	w9, wzr
 8a4:	2a1f03ea 	mov	w10, wzr
 8a8:	9000010c 	adrp	x12, 20000 <exit@GLIBC_2.17>
 8ac:	9101618c 	add	x12, x12, #0x58
 8b0:	8b0b080d 	add	x13, x0, x11, lsl #2
 8b4:	f10ff17f 	cmp	x11, #0x3fc
 8b8:	9100116b 	add	x11, x11, #0x4
 8bc:	29403dae 	ldp	w14, w15, [x13]
 8c0:	294135b0 	ldp	w16, w13, [x13, #8]
 8c4:	924025ce 	and	x14, x14, #0x3ff
 8c8:	924025ef 	and	x15, x15, #0x3ff
 8cc:	92402610 	and	x16, x16, #0x3ff
 8d0:	924025ad 	and	x13, x13, #0x3ff
 8d4:	b86e798e 	ldr	w14, [x12, x14, lsl #2]
 8d8:	b86f798f 	ldr	w15, [x12, x15, lsl #2]
 8dc:	b8707990 	ldr	w16, [x12, x16, lsl #2]
 8e0:	b86d798d 	ldr	w13, [x12, x13, lsl #2]
 8e4:	0b0e0021 	add	w1, w1, w14
 8e8:	0b0f0108 	add	w8, w8, w15
 8ec:	0b100129 	add	w9, w9, w16
 8f0:	0b0d014a 	add	w10, w10, w13
 8f4:	54fffde3 	b.cc	8b0 <window+0x18>  // b.lo, b.ul, b.last
 8f8:	0b080028 	add	w8, w1, w8
 8fc:	0b0a0129 	add	w9, w9, w10
 900:	0b090100 	add	w0, w8, w9
 904:	d65f03c0 	ret

Disassembly of section .fini:
// gather compact

/tmp/bench/v4/gather/compact:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <window>:
 898:	aa1f03e8 	mov	x8, xzr
 89c:	90000109 	adrp	x9, 20000 <exit@GLIBC_2.17>
 8a0:	91016129 	add	x9, x9, #0x58
 8a4:	8b08080a 	add	x10, x0, x8, lsl #2
 8a8:	f10ff11f 	cmp	x8, #0x3fc
 8ac:	91001108 	add	x8, x8, #0x4
 8b0:	2940314b 	ldp	w11, w12, [x10]
 8b4:	2941294d 	ldp	w13, w10, [x10, #8]
 8b8:	9240256b 	and	x11, x11, #0x3ff
 8bc:	9240258c 	and	x12, x12, #0x3ff
 8c0:	924025ad 	and	x13, x13, #0x3ff
 8c4:	9240254a 	and	x10, x10, #0x3ff
 8c8:	b86b792b 	ldr	w11, [x9, x11, lsl #2]
 8cc:	b86c792c 	ldr	w12, [x9, x12, lsl #2]
 8d0:	b86d792d 	ldr	w13, [x9, x13, lsl #2]
 8d4:	b86a792a 	ldr	w10, [x9, x10, lsl #2]
 8d8:	0b0c016b 	add	w11, w11, w12
 8dc:	0b0a01aa 	add	w10, w13, w10
 8e0:	0b0a016a 	add	w10, w11, w10
 8e4:	0b0a0021 	add	w1, w1, w10
 8e8:	54fffde3 	b.cc	8a4 <window+0xc>  // b.lo, b.ul, b.last
 8ec:	2a0103e0 	mov	w0, w1
 8f0:	d65f03c0 	ret

Disassembly of section .fini:
// gather gcc3

/tmp/bench/v4/gather/gcc3:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

00000000000009a0 <window>:
 9a0:	aa0003e2 	mov	x2, x0
 9a4:	90000104 	adrp	x4, 20000 <exit@GLIBC_2.17>
 9a8:	2a0103e0 	mov	w0, w1
 9ac:	91400448 	add	x8, x2, #0x1, lsl #12
 9b0:	9101c084 	add	x4, x4, #0x70
 9b4:	d503201f 	nop
 9b8:	29401c45 	ldp	w5, w7, [x2]
 9bc:	29411843 	ldp	w3, w6, [x2, #8]
 9c0:	924024a5 	and	x5, x5, #0x3ff
 9c4:	924024e7 	and	x7, x7, #0x3ff
 9c8:	91004042 	add	x2, x2, #0x10
 9cc:	92402463 	and	x3, x3, #0x3ff
 9d0:	924024c6 	and	x6, x6, #0x3ff
 9d4:	b8657885 	ldr	w5, [x4, x5, lsl #2]
 9d8:	b8677887 	ldr	w7, [x4, x7, lsl #2]
 9dc:	b8637883 	ldr	w3, [x4, x3, lsl #2]
 9e0:	b8667881 	ldr	w1, [x4, x6, lsl #2]
 9e4:	0b0700a5 	add	w5, w5, w7
 9e8:	0b010063 	add	w3, w3, w1
 9ec:	0b050063 	add	w3, w3, w5
 9f0:	0b030000 	add	w0, w0, w3
 9f4:	eb02011f 	cmp	x8, x2
 9f8:	54fffe01 	b.ne	9b8 <window+0x18>  // b.any
 9fc:	d65f03c0 	ret

Disassembly of section .fini:
// gather clang3

/tmp/bench/v4/gather/clang3:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <window>:
 898:	aa1f03e8 	mov	x8, xzr
 89c:	90000109 	adrp	x9, 20000 <exit@GLIBC_2.17>
 8a0:	91016129 	add	x9, x9, #0x58
 8a4:	8b08080a 	add	x10, x0, x8, lsl #2
 8a8:	f10ff11f 	cmp	x8, #0x3fc
 8ac:	91001108 	add	x8, x8, #0x4
 8b0:	2940314b 	ldp	w11, w12, [x10]
 8b4:	2941294d 	ldp	w13, w10, [x10, #8]
 8b8:	9240256b 	and	x11, x11, #0x3ff
 8bc:	9240258c 	and	x12, x12, #0x3ff
 8c0:	924025ad 	and	x13, x13, #0x3ff
 8c4:	b86b792b 	ldr	w11, [x9, x11, lsl #2]
 8c8:	b86c792c 	ldr	w12, [x9, x12, lsl #2]
 8cc:	b86d792d 	ldr	w13, [x9, x13, lsl #2]
 8d0:	9240254a 	and	x10, x10, #0x3ff
 8d4:	0b01016b 	add	w11, w11, w1
 8d8:	b86a792a 	ldr	w10, [x9, x10, lsl #2]
 8dc:	0b0d018c 	add	w12, w12, w13
 8e0:	0b0c016b 	add	w11, w11, w12
 8e4:	0b0a0161 	add	w1, w11, w10
 8e8:	54fffde3 	b.cc	8a4 <window+0xc>  // b.lo, b.ul, b.last
 8ec:	2a0103e0 	mov	w0, w1
 8f0:	d65f03c0 	ret

Disassembly of section .fini:
