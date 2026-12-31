
/tmp/bench/v41/gather/prefix.elf:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

00000000000008f4 <main>:
 8f4:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 8f8:	528f362a 	mov	w10, #0x79b1                	// #31153
 8fc:	529cd88b 	mov	w11, #0xe6c4                	// #59076
 900:	b9405101 	ldr	w1, [x8, #80]
 904:	72b3c6ea 	movk	w10, #0x9e37, lsl #16
 908:	72af1bab 	movk	w11, #0x78dd, lsl #16
 90c:	4f000500 	movi	v0.4s, #0x8
 910:	90000008 	adrp	x8, 0 <__abi_tag-0x278>
 914:	4e040d42 	dup	v2.4s, w10
 918:	4e040c21 	dup	v1.4s, w1
 91c:	4e040d63 	dup	v3.4s, w11
 920:	3dc2e904 	ldr	q4, [x8, #2976]
 924:	aa1f03e9 	mov	x9, xzr
 928:	b0000108 	adrp	x8, 21000 <__TMC_END__+0xfa8>
 92c:	91016108 	add	x8, x8, #0x58
 930:	4ea48425 	add	v5.4s, v1.4s, v4.4s
 934:	4ea08484 	add	v4.4s, v4.4s, v0.4s
 938:	8b09010a 	add	x10, x8, x9
 93c:	91008129 	add	x9, x9, #0x20
 940:	f140093f 	cmp	x9, #0x2, lsl #12
 944:	4ea29ca5 	mul	v5.4s, v5.4s, v2.4s
 948:	4ea384a6 	add	v6.4s, v5.4s, v3.4s
 94c:	ad001945 	stp	q5, q6, [x10]
 950:	54ffff01 	b.ne	930 <main+0x3c>  // b.any
 954:	52823ae9 	mov	w9, #0x11d7                	// #4567
 958:	aa1f03ea 	mov	x10, xzr
 95c:	1b097c2b 	mul	w11, w1, w9
 960:	90000109 	adrp	x9, 20000 <exit@GLIBC_2.17>
 964:	91016129 	add	x9, x9, #0x58
 968:	1100054c 	add	w12, w10, #0x1
 96c:	1b0a7d4d 	mul	w13, w10, w10
 970:	8b0a092e 	add	x14, x9, x10, lsl #2
 974:	1b0c7d8c 	mul	w12, w12, w12
 978:	9100094a 	add	x10, x10, #0x2
 97c:	f110015f 	cmp	x10, #0x400
 980:	4a0d016d 	eor	w13, w11, w13
 984:	4a0c016c 	eor	w12, w11, w12
 988:	290031cd 	stp	w13, w12, [x14]
 98c:	54fffee1 	b.ne	968 <main+0x74>  // b.any
 990:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
 994:	f9000bfc 	str	x28, [sp, #16]
 998:	910003fd 	mov	x29, sp
 99c:	d1400bff 	sub	sp, sp, #0x2, lsl #12
 9a0:	910003ec 	mov	x12, sp
 9a4:	aa1f03ea 	mov	x10, xzr
 9a8:	2a1f03eb 	mov	w11, wzr
 9ac:	9100118c 	add	x12, x12, #0x4
 9b0:	b90003ff 	str	wzr, [sp]
 9b4:	d37ef54d 	lsl	x13, x10, #2
 9b8:	9100054a 	add	x10, x10, #0x1
 9bc:	f11ffd5f 	cmp	x10, #0x7ff
 9c0:	b86d690e 	ldr	w14, [x8, x13]
 9c4:	120025ce 	and	w14, w14, #0x3ff
 9c8:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 9cc:	0b0e016b 	add	w11, w11, w14
 9d0:	b82d698b 	str	w11, [x12, x13]
 9d4:	54ffff01 	b.ne	9b4 <main+0xc0>  // b.any
 9d8:	52900008 	mov	w8, #0x8000                	// #32768
 9dc:	910003e9 	mov	x9, sp
 9e0:	1200242a 	and	w10, w1, #0x3ff
 9e4:	0b01142c 	add	w12, w1, w1, lsl #5
 9e8:	71000508 	subs	w8, w8, #0x1
 9ec:	8b2a492a 	add	x10, x9, w10, uxtw #2
 9f0:	b950014b 	ldr	w11, [x10, #4096]
 9f4:	b940014a 	ldr	w10, [x10]
 9f8:	4b0a016a 	sub	w10, w11, w10
 9fc:	0b0a0181 	add	w1, w12, w10
 a00:	54ffff01 	b.ne	9e0 <main+0xec>  // b.any
 a04:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 a08:	912ec000 	add	x0, x0, #0xbb0
 a0c:	97ffff4d 	bl	740 <printf@plt>
 a10:	2a1f03e0 	mov	w0, wzr
 a14:	91400bff 	add	sp, sp, #0x2, lsl #12
 a18:	f9400bfc 	ldr	x28, [sp, #16]
 a1c:	a8c27bfd 	ldp	x29, x30, [sp], #32
 a20:	d65f03c0 	ret

Disassembly of section .fini:
