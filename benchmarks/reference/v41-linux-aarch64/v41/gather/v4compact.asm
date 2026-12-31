
/tmp/bench/v41/gather/v4compact.elf:     file format elf64-littleaarch64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000000898 <window>:
 898:	aa1f03e8 	mov	x8, xzr
 89c:	90000109 	adrp	x9, 20000 <exit@GLIBC_2.17>
 8a0:	91016129 	add	x9, x9, #0x58
 8a4:	8b08080a 	add	x10, x0, x8, lsl #2
 8a8:	f10ff11f 	cmp	x8, #0x3fc
 8ac:	91001108 	add	x8, x8, #0x4
 8b0:	2940314b 	ldp	w11, w12, [x10]
 8b4:	2941294d 	ldp	w13, w10, [x10, #8]
 8b8:	9240256b 	and	x11, x11, #0x3ff
 8bc:	9240258c 	and	x12, x12, #0x3ff
 8c0:	924025ad 	and	x13, x13, #0x3ff
 8c4:	9240254a 	and	x10, x10, #0x3ff
 8c8:	b86b792b 	ldr	w11, [x9, x11, lsl #2]
 8cc:	b86c792c 	ldr	w12, [x9, x12, lsl #2]
 8d0:	b86d792d 	ldr	w13, [x9, x13, lsl #2]
 8d4:	b86a792a 	ldr	w10, [x9, x10, lsl #2]
 8d8:	0b0c016b 	add	w11, w11, w12
 8dc:	0b0a01aa 	add	w10, w13, w10
 8e0:	0b0a016a 	add	w10, w11, w10
 8e4:	0b0a0021 	add	w1, w1, w10
 8e8:	54fffde3 	b.cc	8a4 <window+0xc>  // b.lo, b.ul, b.last
 8ec:	2a0103e0 	mov	w0, w1
 8f0:	d65f03c0 	ret

Disassembly of section .fini:
