
gcc.o:     file format elf64-littleaarch64


Disassembly of section .text:

0000000000000000 <window>:
   0:	aa0003e3 	mov	x3, x0
   4:	2a0203e0 	mov	w0, w2
   8:	91400467 	add	x7, x3, #0x1, lsl #12
   c:	d503201f 	nop
  10:	29400865 	ldp	w5, w2, [x3]
  14:	29411864 	ldp	w4, w6, [x3, #8]
  18:	91004063 	add	x3, x3, #0x10
  1c:	b8657825 	ldr	w5, [x1, x5, lsl #2]
  20:	b8627822 	ldr	w2, [x1, x2, lsl #2]
  24:	b8647824 	ldr	w4, [x1, x4, lsl #2]
  28:	b8667826 	ldr	w6, [x1, x6, lsl #2]
  2c:	0b0200a5 	add	w5, w5, w2
  30:	0b060084 	add	w4, w4, w6
  34:	0b050084 	add	w4, w4, w5
  38:	0b040000 	add	w0, w0, w4
  3c:	eb0300ff 	cmp	x7, x3
  40:	54fffe81 	b.ne	10 <window+0x10>  // b.any
  44:	d65f03c0 	ret
