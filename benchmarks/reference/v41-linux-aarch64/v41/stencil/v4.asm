
/tmp/bench/v41/stencil/v4.elf:     file format elf64-littleaarch64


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
 af8:	91302000 	add	x0, x0, #0xc08
 afc:	97ffff11 	bl	740 <printf@plt>
 b00:	2a1f03e0 	mov	w0, wzr
 b04:	a9414ff4 	ldp	x20, x19, [sp, #16]
 b08:	a8c27bfd 	ldp	x29, x30, [sp], #32
 b0c:	d65f03c0 	ret

Disassembly of section .fini:
