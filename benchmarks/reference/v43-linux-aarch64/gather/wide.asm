
wide.o:     file format elf64-littleaarch64


Disassembly of section .text:

0000000000000000 <window>:
   0:	2a1f03ea 	mov	w10, wzr
   4:	2a1f03eb 	mov	w11, wzr
   8:	2a1f03e9 	mov	w9, wzr
   c:	91400408 	add	x8, x0, #0x1, lsl #12
  10:	2940340c 	ldp	w12, w13, [x0]
  14:	29413c0e 	ldp	w14, w15, [x0, #8]
  18:	29424410 	ldp	w16, w17, [x0, #16]
  1c:	b86d782d 	ldr	w13, [x1, x13, lsl #2]
  20:	b86c782c 	ldr	w12, [x1, x12, lsl #2]
  24:	b86e782e 	ldr	w14, [x1, x14, lsl #2]
  28:	b86f782f 	ldr	w15, [x1, x15, lsl #2]
  2c:	0b0d014a 	add	w10, w10, w13
  30:	b8707830 	ldr	w16, [x1, x16, lsl #2]
  34:	b8717831 	ldr	w17, [x1, x17, lsl #2]
  38:	0b0e016b 	add	w11, w11, w14
  3c:	0b0c004c 	add	w12, w2, w12
  40:	0b0f0129 	add	w9, w9, w15
  44:	2943380d 	ldp	w13, w14, [x0, #24]
  48:	91008000 	add	x0, x0, #0x20
  4c:	0b100182 	add	w2, w12, w16
  50:	0b11014a 	add	w10, w10, w17
  54:	eb08001f 	cmp	x0, x8
  58:	b86d782d 	ldr	w13, [x1, x13, lsl #2]
  5c:	b86e782e 	ldr	w14, [x1, x14, lsl #2]
  60:	0b0d016b 	add	w11, w11, w13
  64:	0b0e0129 	add	w9, w9, w14
  68:	54fffd41 	b.ne	10 <window+0x10>  // b.any
  6c:	0b0a0048 	add	w8, w2, w10
  70:	0b090169 	add	w9, w11, w9
  74:	0b090100 	add	w0, w8, w9
  78:	d65f03c0 	ret
