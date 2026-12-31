
/tmp/bench/v41/gather/all.elf:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000904 <main>:
 904:	90000108 	adrp	x8, 20000 <exit@GLIBC_2.17>
 908:	528f362a 	mov	w10, #0x79b1                	// #31153
 90c:	529cd88b 	mov	w11, #0xe6c4                	// #59076
 910:	b9405101 	ldr	w1, [x8, #80]
 914:	72b3c6ea 	movk	w10, #0x9e37, lsl #16
 918:	72af1bab 	movk	w11, #0x78dd, lsl #16
 91c:	4f000500 	movi	v0.4s, #0x8
 920:	90000008 	adrp	x8, 0 <__abi_tag-0x278>
 924:	4e040d42 	dup	v2.4s, w10
 928:	4e040c21 	dup	v1.4s, w1
 92c:	4e040d63 	dup	v3.4s, w11
 930:	3dc2ed04 	ldr	q4, [x8, #2992]
 934:	aa1f03e9 	mov	x9, xzr
 938:	b0000108 	adrp	x8, 21000 <__TMC_END__+0xfa8>
 93c:	91016108 	add	x8, x8, #0x58
 940:	4ea48425 	add	v5.4s, v1.4s, v4.4s
 944:	4ea08484 	add	v4.4s, v4.4s, v0.4s
 948:	8b09010a 	add	x10, x8, x9
 94c:	91008129 	add	x9, x9, #0x20
 950:	f140093f 	cmp	x9, #0x2, lsl #12
 954:	4ea29ca5 	mul	v5.4s, v5.4s, v2.4s
 958:	4ea384a6 	add	v6.4s, v5.4s, v3.4s
 95c:	ad001945 	stp	q5, q6, [x10]
 960:	54ffff01 	b.ne	940 <main+0x3c>  // b.any
 964:	52823ae9 	mov	w9, #0x11d7                	// #4567
 968:	aa1f03ea 	mov	x10, xzr
 96c:	1b097c2b 	mul	w11, w1, w9
 970:	90000109 	adrp	x9, 20000 <exit@GLIBC_2.17>
 974:	91016129 	add	x9, x9, #0x58
 978:	1100054c 	add	w12, w10, #0x1
 97c:	1b0a7d4d 	mul	w13, w10, w10
 980:	8b0a092e 	add	x14, x9, x10, lsl #2
 984:	1b0c7d8c 	mul	w12, w12, w12
 988:	9100094a 	add	x10, x10, #0x2
 98c:	f110015f 	cmp	x10, #0x400
 990:	4a0d016d 	eor	w13, w11, w13
 994:	4a0c016c 	eor	w12, w11, w12
 998:	290031cd 	stp	w13, w12, [x14]
 99c:	54fffee1 	b.ne	978 <main+0x74>  // b.any
 9a0:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
 9a4:	f9000bfc 	str	x28, [sp, #16]
 9a8:	910003fd 	mov	x29, sp
 9ac:	d1400bff 	sub	sp, sp, #0x2, lsl #12
 9b0:	910003ec 	mov	x12, sp
 9b4:	aa1f03ea 	mov	x10, xzr
 9b8:	2a1f03eb 	mov	w11, wzr
 9bc:	9100118c 	add	x12, x12, #0x4
 9c0:	b90003ff 	str	wzr, [sp]
 9c4:	d37ef54d 	lsl	x13, x10, #2
 9c8:	9100054a 	add	x10, x10, #0x1
 9cc:	f11ffd5f 	cmp	x10, #0x7ff
 9d0:	b86d690e 	ldr	w14, [x8, x13]
 9d4:	120025ce 	and	w14, w14, #0x3ff
 9d8:	b86e592e 	ldr	w14, [x9, w14, uxtw #2]
 9dc:	0b0e016b 	add	w11, w11, w14
 9e0:	b82d698b 	str	w11, [x12, x13]
 9e4:	54ffff01 	b.ne	9c4 <main+0xc0>  // b.any
 9e8:	52900008 	mov	w8, #0x8000                	// #32768
 9ec:	910003e9 	mov	x9, sp
 9f0:	1200242a 	and	w10, w1, #0x3ff
 9f4:	0b01142c 	add	w12, w1, w1, lsl #5
 9f8:	71000508 	subs	w8, w8, #0x1
 9fc:	8b2a492a 	add	x10, x9, w10, uxtw #2
 a00:	b950014b 	ldr	w11, [x10, #4096]
 a04:	b940014a 	ldr	w10, [x10]
 a08:	4b0a016a 	sub	w10, w11, w10
 a0c:	0b0a0181 	add	w1, w12, w10
 a10:	54ffff01 	b.ne	9f0 <main+0xec>  // b.any
 a14:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 a18:	912f0000 	add	x0, x0, #0xbc0
 a1c:	97ffff49 	bl	740 <printf@plt>
 a20:	2a1f03e0 	mov	w0, wzr
 a24:	91400bff 	add	sp, sp, #0x2, lsl #12
 a28:	f9400bfc 	ldr	x28, [sp, #16]
 a2c:	a8c27bfd 	ldp	x29, x30, [sp], #32
 a30:	d65f03c0 	ret

Disassembly of section .fini:
