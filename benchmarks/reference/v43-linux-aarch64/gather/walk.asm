
walk.o:     file format elf64-littleaarch64


Disassembly of section .text:

0000000000000000 <window>:
   0:	2a1f03e8 	mov	w8, wzr
   4:	2a1f03e9 	mov	w9, wzr
   8:	2a1f03ea 	mov	w10, wzr
   c:	9140040b 	add	x11, x0, #0x1, lsl #12
  10:	2940340c 	ldp	w12, w13, [x0]
  14:	29413c0e 	ldp	w14, w15, [x0, #8]
  18:	91004000 	add	x0, x0, #0x10
  1c:	b86c782c 	ldr	w12, [x1, x12, lsl #2]
  20:	b86d782d 	ldr	w13, [x1, x13, lsl #2]
  24:	eb0b001f 	cmp	x0, x11
  28:	b86e782e 	ldr	w14, [x1, x14, lsl #2]
  2c:	b86f782f 	ldr	w15, [x1, x15, lsl #2]
  30:	0b0c0042 	add	w2, w2, w12
  34:	0b0d0108 	add	w8, w8, w13
  38:	0b0e0129 	add	w9, w9, w14
  3c:	0b0f014a 	add	w10, w10, w15
  40:	54fffe81 	b.ne	10 <window+0x10>  // b.any
  44:	0b080048 	add	w8, w2, w8
  48:	0b0a0129 	add	w9, w9, w10
  4c:	0b090100 	add	w0, w8, w9
  50:	d65f03c0 	ret
