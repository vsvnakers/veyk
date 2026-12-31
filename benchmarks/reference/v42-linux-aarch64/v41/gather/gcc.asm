
/tmp/bench/v41/gather/gcc.elf:     file format elf64-littleaarch64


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
