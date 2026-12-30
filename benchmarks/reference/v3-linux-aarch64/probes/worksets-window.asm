// gcc
00000000000008e0 <window>:
 8e0:	aa0003e3 	mov	x3, x0
 8e4:	2a0203e0 	mov	w0, w2
 8e8:	91400467 	add	x7, x3, #0x1, lsl #12
 8ec:	d503201f 	nop
 8f0:	29400865 	ldp	w5, w2, [x3]
 8f4:	29411864 	ldp	w4, w6, [x3, #8]
 8f8:	91004063 	add	x3, x3, #0x10
 8fc:	b8657825 	ldr	w5, [x1, x5, lsl #2]
 900:	b8627822 	ldr	w2, [x1, x2, lsl #2]
 904:	b8647824 	ldr	w4, [x1, x4, lsl #2]
 908:	b8667826 	ldr	w6, [x1, x6, lsl #2]
 90c:	0b0200a5 	add	w5, w5, w2
 910:	0b060084 	add	w4, w4, w6
 914:	0b050084 	add	w4, w4, w5
 918:	0b040000 	add	w0, w0, w4
 91c:	eb0300ff 	cmp	x7, x3
 920:	54fffe81 	b.ne	8f0 <window+0x10>  // b.any
 924:	d65f03c0 	ret
// clang
00000000000008d8 <window>:
 8d8:	aa1f03e8 	mov	x8, xzr
 8dc:	8b080809 	add	x9, x0, x8, lsl #2
 8e0:	f10ff11f 	cmp	x8, #0x3fc
 8e4:	91001108 	add	x8, x8, #0x4
 8e8:	29402d2a 	ldp	w10, w11, [x9]
 8ec:	2941252c 	ldp	w12, w9, [x9, #8]
 8f0:	b86a782a 	ldr	w10, [x1, x10, lsl #2]
 8f4:	b86b782b 	ldr	w11, [x1, x11, lsl #2]
 8f8:	b86c782c 	ldr	w12, [x1, x12, lsl #2]
 8fc:	b8697829 	ldr	w9, [x1, x9, lsl #2]
 900:	0b02014a 	add	w10, w10, w2
 904:	0b0c016b 	add	w11, w11, w12
 908:	0b0b014a 	add	w10, w10, w11
 90c:	0b090142 	add	w2, w10, w9
 910:	54fffe63 	b.cc	8dc <window+0x4>  // b.lo, b.ul, b.last
 914:	2a0203e0 	mov	w0, w2
 918:	d65f03c0 	ret
// keep
00000000000008d8 <window>:
 8d8:	aa1f03e8 	mov	x8, xzr
 8dc:	8b080809 	add	x9, x0, x8, lsl #2
 8e0:	f10ff11f 	cmp	x8, #0x3fc
 8e4:	91001108 	add	x8, x8, #0x4
 8e8:	29402d2a 	ldp	w10, w11, [x9]
 8ec:	2941252c 	ldp	w12, w9, [x9, #8]
 8f0:	b86a782a 	ldr	w10, [x1, x10, lsl #2]
 8f4:	b86b782b 	ldr	w11, [x1, x11, lsl #2]
 8f8:	b86c782c 	ldr	w12, [x1, x12, lsl #2]
 8fc:	b8697829 	ldr	w9, [x1, x9, lsl #2]
 900:	0b02014a 	add	w10, w10, w2
 904:	0b0c016b 	add	w11, w11, w12
 908:	0b0b014a 	add	w10, w10, w11
 90c:	0b090142 	add	w2, w10, w9
 910:	54fffe63 	b.cc	8dc <window+0x4>  // b.lo, b.ul, b.last
 914:	2a0203e0 	mov	w0, w2
 918:	d65f03c0 	ret
// late
00000000000008d8 <window>:
 8d8:	aa1f03e8 	mov	x8, xzr
 8dc:	8b080809 	add	x9, x0, x8, lsl #2
 8e0:	f10ff11f 	cmp	x8, #0x3fc
 8e4:	91001108 	add	x8, x8, #0x4
 8e8:	29402d2a 	ldp	w10, w11, [x9]
 8ec:	2941252c 	ldp	w12, w9, [x9, #8]
 8f0:	b86a782a 	ldr	w10, [x1, x10, lsl #2]
 8f4:	b86b782b 	ldr	w11, [x1, x11, lsl #2]
 8f8:	b86c782c 	ldr	w12, [x1, x12, lsl #2]
 8fc:	b8697829 	ldr	w9, [x1, x9, lsl #2]
 900:	0b0b014a 	add	w10, w10, w11
 904:	0b090189 	add	w9, w12, w9
 908:	0b090149 	add	w9, w10, w9
 90c:	0b090042 	add	w2, w2, w9
 910:	54fffe63 	b.cc	8dc <window+0x4>  // b.lo, b.ul, b.last
 914:	2a0203e0 	mov	w0, w2
 918:	d65f03c0 	ret
// pair
00000000000008d8 <window>:
 8d8:	aa1f03e9 	mov	x9, xzr
 8dc:	2a1f03e8 	mov	w8, wzr
 8e0:	8b09080a 	add	x10, x0, x9, lsl #2
 8e4:	f10ff13f 	cmp	x9, #0x3fc
 8e8:	91001129 	add	x9, x9, #0x4
 8ec:	2940314b 	ldp	w11, w12, [x10]
 8f0:	2941294d 	ldp	w13, w10, [x10, #8]
 8f4:	b86b782b 	ldr	w11, [x1, x11, lsl #2]
 8f8:	b86c782c 	ldr	w12, [x1, x12, lsl #2]
 8fc:	b86d782d 	ldr	w13, [x1, x13, lsl #2]
 900:	b86a782a 	ldr	w10, [x1, x10, lsl #2]
 904:	0b0c016b 	add	w11, w11, w12
 908:	0b0a01aa 	add	w10, w13, w10
 90c:	0b0b0042 	add	w2, w2, w11
 910:	0b0a0108 	add	w8, w8, w10
 914:	54fffe63 	b.cc	8e0 <window+0x8>  // b.lo, b.ul, b.last
 918:	0b080040 	add	w0, w2, w8
 91c:	d65f03c0 	ret
// full
00000000000008d8 <window>:
 8d8:	aa1f03eb 	mov	x11, xzr
 8dc:	2a1f03e8 	mov	w8, wzr
 8e0:	2a1f03e9 	mov	w9, wzr
 8e4:	2a1f03ea 	mov	w10, wzr
 8e8:	8b0b080c 	add	x12, x0, x11, lsl #2
 8ec:	f10ff17f 	cmp	x11, #0x3fc
 8f0:	9100116b 	add	x11, x11, #0x4
 8f4:	2940398d 	ldp	w13, w14, [x12]
 8f8:	2941318f 	ldp	w15, w12, [x12, #8]
 8fc:	b86d782d 	ldr	w13, [x1, x13, lsl #2]
 900:	b86e782e 	ldr	w14, [x1, x14, lsl #2]
 904:	b86f782f 	ldr	w15, [x1, x15, lsl #2]
 908:	b86c782c 	ldr	w12, [x1, x12, lsl #2]
 90c:	0b0d0042 	add	w2, w2, w13
 910:	0b0e0108 	add	w8, w8, w14
 914:	0b0f0129 	add	w9, w9, w15
 918:	0b0c014a 	add	w10, w10, w12
 91c:	54fffe63 	b.cc	8e8 <window+0x10>  // b.lo, b.ul, b.last
 920:	0b080048 	add	w8, w2, w8
 924:	0b0a0129 	add	w9, w9, w10
 928:	0b090100 	add	w0, w8, w9
 92c:	d65f03c0 	ret
// auto
00000000000008d8 <window>:
 8d8:	aa1f03eb 	mov	x11, xzr
 8dc:	2a1f03e8 	mov	w8, wzr
 8e0:	2a1f03e9 	mov	w9, wzr
 8e4:	2a1f03ea 	mov	w10, wzr
 8e8:	8b0b080c 	add	x12, x0, x11, lsl #2
 8ec:	f10ff17f 	cmp	x11, #0x3fc
 8f0:	9100116b 	add	x11, x11, #0x4
 8f4:	2940398d 	ldp	w13, w14, [x12]
 8f8:	2941318f 	ldp	w15, w12, [x12, #8]
 8fc:	b86d782d 	ldr	w13, [x1, x13, lsl #2]
 900:	b86e782e 	ldr	w14, [x1, x14, lsl #2]
 904:	b86f782f 	ldr	w15, [x1, x15, lsl #2]
 908:	b86c782c 	ldr	w12, [x1, x12, lsl #2]
 90c:	0b0d0042 	add	w2, w2, w13
 910:	0b0e0108 	add	w8, w8, w14
 914:	0b0f0129 	add	w9, w9, w15
 918:	0b0c014a 	add	w10, w10, w12
 91c:	54fffe63 	b.cc	8e8 <window+0x10>  // b.lo, b.ul, b.last
 920:	0b080048 	add	w8, w2, w8
 924:	0b0a0129 	add	w9, w9, w10
 928:	0b090100 	add	w0, w8, w9
 92c:	d65f03c0 	ret
