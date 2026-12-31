
/tmp/bench/v41/gather/v4compact.elf:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

00000000000008f4 <main>:
 8f4:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
 8f8:	a9014ff4 	stp	x20, x19, [sp, #16]
 8fc:	910003fd 	mov	x29, sp
 900:	90000109 	adrp	x9, 20000 <exit@GLIBC_2.17>
 904:	528f362a 	mov	w10, #0x79b1                	// #31153
 908:	529cd88b 	mov	w11, #0xe6c4                	// #59076
 90c:	b9405121 	ldr	w1, [x9, #80]
 910:	72b3c6ea 	movk	w10, #0x9e37, lsl #16
 914:	72af1bab 	movk	w11, #0x78dd, lsl #16
 918:	4f000500 	movi	v0.4s, #0x8
 91c:	90000009 	adrp	x9, 0 <__abi_tag-0x278>
 920:	4e040d42 	dup	v2.4s, w10
 924:	4e040c21 	dup	v1.4s, w1
 928:	4e040d63 	dup	v3.4s, w11
 92c:	3dc2d524 	ldr	q4, [x9, #2896]
 930:	aa1f03e8 	mov	x8, xzr
 934:	b0000113 	adrp	x19, 21000 <__TMC_END__+0xfa8>
 938:	91016273 	add	x19, x19, #0x58
 93c:	4ea48425 	add	v5.4s, v1.4s, v4.4s
 940:	4ea08484 	add	v4.4s, v4.4s, v0.4s
 944:	8b080269 	add	x9, x19, x8
 948:	91008108 	add	x8, x8, #0x20
 94c:	f140091f 	cmp	x8, #0x2, lsl #12
 950:	4ea29ca5 	mul	v5.4s, v5.4s, v2.4s
 954:	4ea384a6 	add	v6.4s, v5.4s, v3.4s
 958:	ad001925 	stp	q5, q6, [x9]
 95c:	54ffff01 	b.ne	93c <main+0x48>  // b.any
 960:	52823ae9 	mov	w9, #0x11d7                	// #4567
 964:	aa1f03e8 	mov	x8, xzr
 968:	9000010a 	adrp	x10, 20000 <exit@GLIBC_2.17>
 96c:	9101614a 	add	x10, x10, #0x58
 970:	1b097c29 	mul	w9, w1, w9
 974:	1100050b 	add	w11, w8, #0x1
 978:	1b087d0c 	mul	w12, w8, w8
 97c:	8b08094d 	add	x13, x10, x8, lsl #2
 980:	1b0b7d6b 	mul	w11, w11, w11
 984:	91000908 	add	x8, x8, #0x2
 988:	f110011f 	cmp	x8, #0x400
 98c:	4a0c012c 	eor	w12, w9, w12
 990:	4a0b012b 	eor	w11, w9, w11
 994:	29002dac 	stp	w12, w11, [x13]
 998:	54fffee1 	b.ne	974 <main+0x80>  // b.any
 99c:	52900014 	mov	w20, #0x8000                	// #32768
 9a0:	12002428 	and	w8, w1, #0x3ff
 9a4:	0b011421 	add	w1, w1, w1, lsl #5
 9a8:	8b284a60 	add	x0, x19, w8, uxtw #2
 9ac:	97ffffbb 	bl	898 <window>
 9b0:	71000694 	subs	w20, w20, #0x1
 9b4:	2a0003e1 	mov	w1, w0
 9b8:	54ffff41 	b.ne	9a0 <main+0xac>  // b.any
 9bc:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 9c0:	912d8000 	add	x0, x0, #0xb60
 9c4:	97ffff5f 	bl	740 <printf@plt>
 9c8:	2a1f03e0 	mov	w0, wzr
 9cc:	a9414ff4 	ldp	x20, x19, [sp, #16]
 9d0:	a8c27bfd 	ldp	x29, x30, [sp], #32
 9d4:	d65f03c0 	ret

Disassembly of section .fini:
