
/tmp/bench/v41/stencil/clang.elf:     file format elf64-littleaarch64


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
 9b8:	912b1000 	add	x0, x0, #0xac4
 9bc:	97ffff61 	bl	740 <printf@plt>
 9c0:	2a1f03e0 	mov	w0, wzr
 9c4:	a8c17bfd 	ldp	x29, x30, [sp], #16
 9c8:	d65f03c0 	ret

Disassembly of section .fini:
