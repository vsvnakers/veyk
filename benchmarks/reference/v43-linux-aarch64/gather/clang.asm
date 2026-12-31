
clang.o:     file format elf64-littleaarch64


Disassembly of section .text:

0000000000000000 <window>:
   0:	aa1f03e8 	mov	x8, xzr
   4:	8b080809 	add	x9, x0, x8, lsl #2
   8:	f10ff11f 	cmp	x8, #0x3fc
   c:	91001108 	add	x8, x8, #0x4
  10:	29402d2a 	ldp	w10, w11, [x9]
  14:	2941252c 	ldp	w12, w9, [x9, #8]
  18:	b86a782a 	ldr	w10, [x1, x10, lsl #2]
  1c:	b86b782b 	ldr	w11, [x1, x11, lsl #2]
  20:	b86c782c 	ldr	w12, [x1, x12, lsl #2]
  24:	b8697829 	ldr	w9, [x1, x9, lsl #2]
  28:	0b02014a 	add	w10, w10, w2
  2c:	0b0c016b 	add	w11, w11, w12
  30:	0b0b014a 	add	w10, w10, w11
  34:	0b090142 	add	w2, w10, w9
  38:	54fffe63 	b.cc	4 <window+0x4>  // b.lo, b.ul, b.last
  3c:	2a0203e0 	mov	w0, w2
  40:	d65f03c0 	ret
