
/tmp/bench/v41/gather/without-prefix.elf:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <window>:
 898:	2a1f03e8 	mov	w8, wzr
 89c:	2a1f03e9 	mov	w9, wzr
 8a0:	2a1f03ea 	mov	w10, wzr
 8a4:	9140040b 	add	x11, x0, #0x1, lsl #12
 8a8:	9000010c 	adrp	x12, 20000 <exit@GLIBC_2.17>
 8ac:	9101618c 	add	x12, x12, #0x58
 8b0:	2940380d 	ldp	w13, w14, [x0]
 8b4:	2941400f 	ldp	w15, w16, [x0, #8]
 8b8:	91004000 	add	x0, x0, #0x10
 8bc:	924025ad 	and	x13, x13, #0x3ff
 8c0:	924025ce 	and	x14, x14, #0x3ff
 8c4:	eb0b001f 	cmp	x0, x11
 8c8:	924025ef 	and	x15, x15, #0x3ff
 8cc:	92402610 	and	x16, x16, #0x3ff
 8d0:	b86d798d 	ldr	w13, [x12, x13, lsl #2]
 8d4:	b86e798e 	ldr	w14, [x12, x14, lsl #2]
 8d8:	b86f798f 	ldr	w15, [x12, x15, lsl #2]
 8dc:	b8707990 	ldr	w16, [x12, x16, lsl #2]
 8e0:	0b0d0021 	add	w1, w1, w13
 8e4:	0b0e0108 	add	w8, w8, w14
 8e8:	0b0f0129 	add	w9, w9, w15
 8ec:	0b10014a 	add	w10, w10, w16
 8f0:	54fffe01 	b.ne	8b0 <window+0x18>  // b.any
 8f4:	0b080028 	add	w8, w1, w8
 8f8:	0b0a0129 	add	w9, w9, w10
 8fc:	0b090100 	add	w0, w8, w9
 900:	d65f03c0 	ret

Disassembly of section .fini:
