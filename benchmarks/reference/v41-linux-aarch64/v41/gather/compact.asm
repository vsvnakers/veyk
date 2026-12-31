
/tmp/bench/v41/gather/compact.elf:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <window>:
 898:	91400408 	add	x8, x0, #0x1, lsl #12
 89c:	90000109 	adrp	x9, 20000 <exit@GLIBC_2.17>
 8a0:	91016129 	add	x9, x9, #0x58
 8a4:	29402c0a 	ldp	w10, w11, [x0]
 8a8:	2941340c 	ldp	w12, w13, [x0, #8]
 8ac:	91004000 	add	x0, x0, #0x10
 8b0:	9240254a 	and	x10, x10, #0x3ff
 8b4:	9240256b 	and	x11, x11, #0x3ff
 8b8:	eb08001f 	cmp	x0, x8
 8bc:	9240258c 	and	x12, x12, #0x3ff
 8c0:	924025ad 	and	x13, x13, #0x3ff
 8c4:	b86a792a 	ldr	w10, [x9, x10, lsl #2]
 8c8:	b86b792b 	ldr	w11, [x9, x11, lsl #2]
 8cc:	b86c792c 	ldr	w12, [x9, x12, lsl #2]
 8d0:	b86d792d 	ldr	w13, [x9, x13, lsl #2]
 8d4:	0b0b014a 	add	w10, w10, w11
 8d8:	0b0d018b 	add	w11, w12, w13
 8dc:	0b0b014a 	add	w10, w10, w11
 8e0:	0b0a0021 	add	w1, w1, w10
 8e4:	54fffe01 	b.ne	8a4 <window+0xc>  // b.any
 8e8:	2a0103e0 	mov	w0, w1
 8ec:	d65f03c0 	ret

Disassembly of section .fini:
