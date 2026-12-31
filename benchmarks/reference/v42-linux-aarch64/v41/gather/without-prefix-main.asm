
/tmp/bench/v41/gather/without-prefix.elf:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000904 <main>:
 904:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
 908:	a9014ff4 	stp	x20, x19, [sp, #16]
 90c:	910003fd 	mov	x29, sp
 910:	90000109 	adrp	x9, 20000 <exit@GLIBC_2.17>
 914:	528f362a 	mov	w10, #0x79b1                	// #31153
 918:	529cd88b 	mov	w11, #0xe6c4                	// #59076
 91c:	b9405121 	ldr	w1, [x9, #80]
 920:	72b3c6ea 	movk	w10, #0x9e37, lsl #16
 924:	72af1bab 	movk	w11, #0x78dd, lsl #16
 928:	4f000500 	movi	v0.4s, #0x8
 92c:	90000009 	adrp	x9, 0 <__abi_tag-0x278>
 930:	4e040d42 	dup	v2.4s, w10
 934:	4e040c21 	dup	v1.4s, w1
 938:	4e040d63 	dup	v3.4s, w11
 93c:	3dc2d924 	ldr	q4, [x9, #2912]
 940:	aa1f03e8 	mov	x8, xzr
 944:	b0000113 	adrp	x19, 21000 <__TMC_END__+0xfa8>
 948:	91016273 	add	x19, x19, #0x58
 94c:	4ea48425 	add	v5.4s, v1.4s, v4.4s
 950:	4ea08484 	add	v4.4s, v4.4s, v0.4s
 954:	8b080269 	add	x9, x19, x8
 958:	91008108 	add	x8, x8, #0x20
 95c:	f140091f 	cmp	x8, #0x2, lsl #12
 960:	4ea29ca5 	mul	v5.4s, v5.4s, v2.4s
 964:	4ea384a6 	add	v6.4s, v5.4s, v3.4s
 968:	ad001925 	stp	q5, q6, [x9]
 96c:	54ffff01 	b.ne	94c <main+0x48>  // b.any
 970:	52823ae9 	mov	w9, #0x11d7                	// #4567
 974:	aa1f03e8 	mov	x8, xzr
 978:	9000010a 	adrp	x10, 20000 <exit@GLIBC_2.17>
 97c:	9101614a 	add	x10, x10, #0x58
 980:	1b097c29 	mul	w9, w1, w9
 984:	1100050b 	add	w11, w8, #0x1
 988:	1b087d0c 	mul	w12, w8, w8
 98c:	8b08094d 	add	x13, x10, x8, lsl #2
 990:	1b0b7d6b 	mul	w11, w11, w11
 994:	91000908 	add	x8, x8, #0x2
 998:	f110011f 	cmp	x8, #0x400
 99c:	4a0c012c 	eor	w12, w9, w12
 9a0:	4a0b012b 	eor	w11, w9, w11
 9a4:	29002dac 	stp	w12, w11, [x13]
 9a8:	54fffee1 	b.ne	984 <main+0x80>  // b.any
 9ac:	52900014 	mov	w20, #0x8000                	// #32768
 9b0:	12002428 	and	w8, w1, #0x3ff
 9b4:	0b011421 	add	w1, w1, w1, lsl #5
 9b8:	8b284a60 	add	x0, x19, w8, uxtw #2
 9bc:	97ffffb7 	bl	898 <window>
 9c0:	71000694 	subs	w20, w20, #0x1
 9c4:	2a0003e1 	mov	w1, w0
 9c8:	54ffff41 	b.ne	9b0 <main+0xac>  // b.any
 9cc:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 9d0:	912dc000 	add	x0, x0, #0xb70
 9d4:	97ffff5b 	bl	740 <printf@plt>
 9d8:	2a1f03e0 	mov	w0, wzr
 9dc:	a9414ff4 	ldp	x20, x19, [sp, #16]
 9e0:	a8c27bfd 	ldp	x29, x30, [sp], #32
 9e4:	d65f03c0 	ret

Disassembly of section .fini:
