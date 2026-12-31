
/tmp/bench/v41/stencil/stencil.elf:     file format elf64-littleaarch64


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
 954:	52807fcb 	mov	w11, #0x3fe                 	// #1022
 958:	5280800c 	mov	w12, #0x400                 	// #1024
 95c:	14000006 	b	974 <main+0xdc>
 960:	0b01142e 	add	w14, w1, w1, lsl #5
 964:	1100054a 	add	w10, w10, #0x1
 968:	7110015f 	cmp	w10, #0x400
 96c:	0b0e01a1 	add	w1, w13, w14
 970:	540007c0 	b.eq	a68 <main+0x1d0>  // b.none
 974:	aa1f03ee 	mov	x14, xzr
 978:	2a1f03ed 	mov	w13, wzr
 97c:	14000011 	b	9c0 <main+0x128>
 980:	0b0e002f 	add	w15, w1, w14
 984:	510005f0 	sub	w16, w15, #0x1
 988:	120025f1 	and	w17, w15, #0x3ff
 98c:	110005ef 	add	w15, w15, #0x1
 990:	12002610 	and	w16, w16, #0x3ff
 994:	b8715931 	ldr	w17, [x9, w17, uxtw #2]
 998:	120025ef 	and	w15, w15, #0x3ff
 99c:	b8705930 	ldr	w16, [x9, w16, uxtw #2]
 9a0:	b86f592f 	ldr	w15, [x9, w15, uxtw #2]
 9a4:	0b110610 	add	w16, w16, w17, lsl #1
 9a8:	b86e7911 	ldr	w17, [x8, x14, lsl #2]
 9ac:	910005ce 	add	x14, x14, #0x1
 9b0:	0b0f020f 	add	w15, w16, w15
 9b4:	1b1135ed 	madd	w13, w15, w17, w13
 9b8:	f11001df 	cmp	x14, #0x400
 9bc:	54fffd20 	b.eq	960 <main+0xc8>  // b.none
 9c0:	0b0e002f 	add	w15, w1, w14
 9c4:	cb0e0191 	sub	x17, x12, x14
 9c8:	510005ef 	sub	w15, w15, #0x1
 9cc:	120025f0 	and	w16, w15, #0x3ff
 9d0:	6b10016f 	subs	w15, w11, w16
 9d4:	1a8f33ef 	csel	w15, wzr, w15, cc	// cc = lo, ul, last
 9d8:	eb0f023f 	cmp	x17, x15
 9dc:	9a8f322f 	csel	x15, x17, x15, cc	// cc = lo, ul, last
 9e0:	f27d19ef 	ands	x15, x15, #0x3f8
 9e4:	54fffce0 	b.eq	980 <main+0xe8>  // b.none
 9e8:	6f00e400 	movi	v0.2d, #0x0
 9ec:	6f00e401 	movi	v1.2d, #0x0
 9f0:	8b304930 	add	x16, x9, w16, uxtw #2
 9f4:	91004210 	add	x16, x16, #0x10
 9f8:	4e041da0 	mov	v0.s[0], w13
 9fc:	8b0e090d 	add	x13, x8, x14, lsl #2
 a00:	8b0f01ce 	add	x14, x14, x15
 a04:	910041ad 	add	x13, x13, #0x10
 a08:	ad7f8e02 	ldp	q2, q3, [x16, #-16]
 a0c:	f10021ef 	subs	x15, x15, #0x8
 a10:	3cdf4204 	ldur	q4, [x16, #-12]
 a14:	3cc04205 	ldur	q5, [x16, #4]
 a18:	3cdf8206 	ldur	q6, [x16, #-8]
 a1c:	3cc08207 	ldur	q7, [x16, #8]
 a20:	91008210 	add	x16, x16, #0x20
 a24:	4ea48484 	add	v4.4s, v4.4s, v4.4s
 a28:	4ea584a5 	add	v5.4s, v5.4s, v5.4s
 a2c:	4ea68442 	add	v2.4s, v2.4s, v6.4s
 a30:	4ea78463 	add	v3.4s, v3.4s, v7.4s
 a34:	4ea28482 	add	v2.4s, v4.4s, v2.4s
 a38:	4ea384a3 	add	v3.4s, v5.4s, v3.4s
 a3c:	ad7f95a4 	ldp	q4, q5, [x13, #-16]
 a40:	910081ad 	add	x13, x13, #0x20
 a44:	4ea49440 	mla	v0.4s, v2.4s, v4.4s
 a48:	4ea59461 	mla	v1.4s, v3.4s, v5.4s
 a4c:	54fffde1 	b.ne	a08 <main+0x170>  // b.any
 a50:	4ea08420 	add	v0.4s, v1.4s, v0.4s
 a54:	4eb1b800 	addv	s0, v0.4s
 a58:	1e26000d 	fmov	w13, s0
 a5c:	f11001df 	cmp	x14, #0x400
 a60:	54fffb01 	b.ne	9c0 <main+0x128>  // b.any
 a64:	17ffffbf 	b	960 <main+0xc8>
 a68:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 a6c:	912de000 	add	x0, x0, #0xb78
 a70:	97ffff34 	bl	740 <printf@plt>
 a74:	2a1f03e0 	mov	w0, wzr
 a78:	a8c17bfd 	ldp	x29, x30, [sp], #16
 a7c:	d65f03c0 	ret

Disassembly of section .fini:
