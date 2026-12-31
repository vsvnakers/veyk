
/tmp/bench/v41/gather/gather.elf:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

00000000000008f0 <main>:
 8f0:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
 8f4:	a9014ff4 	stp	x20, x19, [sp, #16]
 8f8:	910003fd 	mov	x29, sp
 8fc:	90000109 	adrp	x9, 20000 <exit@GLIBC_2.17>
 900:	528f362a 	mov	w10, #0x79b1                	// #31153
 904:	529cd88b 	mov	w11, #0xe6c4                	// #59076
 908:	b9405121 	ldr	w1, [x9, #80]
 90c:	72b3c6ea 	movk	w10, #0x9e37, lsl #16
 910:	72af1bab 	movk	w11, #0x78dd, lsl #16
 914:	4f000500 	movi	v0.4s, #0x8
 918:	90000009 	adrp	x9, 0 <__abi_tag-0x278>
 91c:	4e040d42 	dup	v2.4s, w10
 920:	4e040c21 	dup	v1.4s, w1
 924:	4e040d63 	dup	v3.4s, w11
 928:	3dc2d524 	ldr	q4, [x9, #2896]
 92c:	aa1f03e8 	mov	x8, xzr
 930:	b0000113 	adrp	x19, 21000 <__TMC_END__+0xfa8>
 934:	91016273 	add	x19, x19, #0x58
 938:	4ea48425 	add	v5.4s, v1.4s, v4.4s
 93c:	4ea08484 	add	v4.4s, v4.4s, v0.4s
 940:	8b080269 	add	x9, x19, x8
 944:	91008108 	add	x8, x8, #0x20
 948:	f140091f 	cmp	x8, #0x2, lsl #12
 94c:	4ea29ca5 	mul	v5.4s, v5.4s, v2.4s
 950:	4ea384a6 	add	v6.4s, v5.4s, v3.4s
 954:	ad001925 	stp	q5, q6, [x9]
 958:	54ffff01 	b.ne	938 <main+0x48>  // b.any
 95c:	52823ae9 	mov	w9, #0x11d7                	// #4567
 960:	aa1f03e8 	mov	x8, xzr
 964:	9000010a 	adrp	x10, 20000 <exit@GLIBC_2.17>
 968:	9101614a 	add	x10, x10, #0x58
 96c:	1b097c29 	mul	w9, w1, w9
 970:	1100050b 	add	w11, w8, #0x1
 974:	1b087d0c 	mul	w12, w8, w8
 978:	8b08094d 	add	x13, x10, x8, lsl #2
 97c:	1b0b7d6b 	mul	w11, w11, w11
 980:	91000908 	add	x8, x8, #0x2
 984:	f110011f 	cmp	x8, #0x400
 988:	4a0c012c 	eor	w12, w9, w12
 98c:	4a0b012b 	eor	w11, w9, w11
 990:	29002dac 	stp	w12, w11, [x13]
 994:	54fffee1 	b.ne	970 <main+0x80>  // b.any
 998:	52900014 	mov	w20, #0x8000                	// #32768
 99c:	12002428 	and	w8, w1, #0x3ff
 9a0:	0b011421 	add	w1, w1, w1, lsl #5
 9a4:	8b284a60 	add	x0, x19, w8, uxtw #2
 9a8:	97ffffbc 	bl	898 <window>
 9ac:	71000694 	subs	w20, w20, #0x1
 9b0:	2a0003e1 	mov	w1, w0
 9b4:	54ffff41 	b.ne	99c <main+0xac>  // b.any
 9b8:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 9bc:	912d8000 	add	x0, x0, #0xb60
 9c0:	97ffff60 	bl	740 <printf@plt>
 9c4:	2a1f03e0 	mov	w0, wzr
 9c8:	a9414ff4 	ldp	x20, x19, [sp, #16]
 9cc:	a8c27bfd 	ldp	x29, x30, [sp], #32
 9d0:	d65f03c0 	ret

Disassembly of section .fini:
