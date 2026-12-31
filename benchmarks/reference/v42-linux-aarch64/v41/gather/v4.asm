
/tmp/bench/v41/gather/v4.elf:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <window>:
 898:	aa1f03eb 	mov	x11, xzr
 89c:	2a1f03e8 	mov	w8, wzr
 8a0:	2a1f03e9 	mov	w9, wzr
 8a4:	2a1f03ea 	mov	w10, wzr
 8a8:	9000010c 	adrp	x12, 20000 <exit@GLIBC_2.17>
 8ac:	9101618c 	add	x12, x12, #0x58
 8b0:	8b0b080d 	add	x13, x0, x11, lsl #2
 8b4:	f10ff17f 	cmp	x11, #0x3fc
 8b8:	9100116b 	add	x11, x11, #0x4
 8bc:	29403dae 	ldp	w14, w15, [x13]
 8c0:	294135b0 	ldp	w16, w13, [x13, #8]
 8c4:	924025ce 	and	x14, x14, #0x3ff
 8c8:	924025ef 	and	x15, x15, #0x3ff
 8cc:	92402610 	and	x16, x16, #0x3ff
 8d0:	924025ad 	and	x13, x13, #0x3ff
 8d4:	b86e798e 	ldr	w14, [x12, x14, lsl #2]
 8d8:	b86f798f 	ldr	w15, [x12, x15, lsl #2]
 8dc:	b8707990 	ldr	w16, [x12, x16, lsl #2]
 8e0:	b86d798d 	ldr	w13, [x12, x13, lsl #2]
 8e4:	0b0e0021 	add	w1, w1, w14
 8e8:	0b0f0108 	add	w8, w8, w15
 8ec:	0b100129 	add	w9, w9, w16
 8f0:	0b0d014a 	add	w10, w10, w13
 8f4:	54fffde3 	b.cc	8b0 <window+0x18>  // b.lo, b.ul, b.last
 8f8:	0b080028 	add	w8, w1, w8
 8fc:	0b0a0129 	add	w9, w9, w10
 900:	0b090100 	add	w0, w8, w9
 904:	d65f03c0 	ret

Disassembly of section .fini:
