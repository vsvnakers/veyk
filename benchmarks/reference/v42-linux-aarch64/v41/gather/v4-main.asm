
/tmp/bench/v41/gather/v4.elf:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000908 <main>:
 908:	a9be7bfd 	stp	x29, x30, [sp, #-32]!
 90c:	a9014ff4 	stp	x20, x19, [sp, #16]
 910:	910003fd 	mov	x29, sp
 914:	90000109 	adrp	x9, 20000 <exit@GLIBC_2.17>
 918:	528f362a 	mov	w10, #0x79b1                	// #31153
 91c:	529cd88b 	mov	w11, #0xe6c4                	// #59076
 920:	b9405121 	ldr	w1, [x9, #80]
 924:	72b3c6ea 	movk	w10, #0x9e37, lsl #16
 928:	72af1bab 	movk	w11, #0x78dd, lsl #16
 92c:	4f000500 	movi	v0.4s, #0x8
 930:	90000009 	adrp	x9, 0 <__abi_tag-0x278>
 934:	4e040d42 	dup	v2.4s, w10
 938:	4e040c21 	dup	v1.4s, w1
 93c:	4e040d63 	dup	v3.4s, w11
 940:	3dc2d924 	ldr	q4, [x9, #2912]
 944:	aa1f03e8 	mov	x8, xzr
 948:	b0000113 	adrp	x19, 21000 <__TMC_END__+0xfa8>
 94c:	91016273 	add	x19, x19, #0x58
 950:	4ea48425 	add	v5.4s, v1.4s, v4.4s
 954:	4ea08484 	add	v4.4s, v4.4s, v0.4s
 958:	8b080269 	add	x9, x19, x8
 95c:	91008108 	add	x8, x8, #0x20
 960:	f140091f 	cmp	x8, #0x2, lsl #12
 964:	4ea29ca5 	mul	v5.4s, v5.4s, v2.4s
 968:	4ea384a6 	add	v6.4s, v5.4s, v3.4s
 96c:	ad001925 	stp	q5, q6, [x9]
 970:	54ffff01 	b.ne	950 <main+0x48>  // b.any
 974:	52823ae9 	mov	w9, #0x11d7                	// #4567
 978:	aa1f03e8 	mov	x8, xzr
 97c:	9000010a 	adrp	x10, 20000 <exit@GLIBC_2.17>
 980:	9101614a 	add	x10, x10, #0x58
 984:	1b097c29 	mul	w9, w1, w9
 988:	1100050b 	add	w11, w8, #0x1
 98c:	1b087d0c 	mul	w12, w8, w8
 990:	8b08094d 	add	x13, x10, x8, lsl #2
 994:	1b0b7d6b 	mul	w11, w11, w11
 998:	91000908 	add	x8, x8, #0x2
 99c:	f110011f 	cmp	x8, #0x400
 9a0:	4a0c012c 	eor	w12, w9, w12
 9a4:	4a0b012b 	eor	w11, w9, w11
 9a8:	29002dac 	stp	w12, w11, [x13]
 9ac:	54fffee1 	b.ne	988 <main+0x80>  // b.any
 9b0:	52900014 	mov	w20, #0x8000                	// #32768
 9b4:	12002428 	and	w8, w1, #0x3ff
 9b8:	0b011421 	add	w1, w1, w1, lsl #5
 9bc:	8b284a60 	add	x0, x19, w8, uxtw #2
 9c0:	97ffffb6 	bl	898 <window>
 9c4:	71000694 	subs	w20, w20, #0x1
 9c8:	2a0003e1 	mov	w1, w0
 9cc:	54ffff41 	b.ne	9b4 <main+0xac>  // b.any
 9d0:	90000000 	adrp	x0, 0 <__abi_tag-0x278>
 9d4:	912dc000 	add	x0, x0, #0xb70
 9d8:	97ffff5a 	bl	740 <printf@plt>
 9dc:	2a1f03e0 	mov	w0, wzr
 9e0:	a9414ff4 	ldp	x20, x19, [sp, #16]
 9e4:	a8c27bfd 	ldp	x29, x30, [sp], #32
 9e8:	d65f03c0 	ret

Disassembly of section .fini:
