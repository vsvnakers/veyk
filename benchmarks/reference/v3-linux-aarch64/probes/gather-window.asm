// gcc
00000000000008a0 <window>:
 8a0:	aa0003e2 	mov	x2, x0
 8a4:	90000104 	adrp	x4, 20000 <__libc_start_main@GLIBC_2.34>
 8a8:	2a0103e0 	mov	w0, w1
 8ac:	91400448 	add	x8, x2, #0x1, lsl #12
 8b0:	91014084 	add	x4, x4, #0x50
 8b4:	d503201f 	nop
 8b8:	29401c45 	ldp	w5, w7, [x2]
 8bc:	29411843 	ldp	w3, w6, [x2, #8]
 8c0:	924024a5 	and	x5, x5, #0x3ff
 8c4:	924024e7 	and	x7, x7, #0x3ff
 8c8:	91004042 	add	x2, x2, #0x10
 8cc:	92402463 	and	x3, x3, #0x3ff
 8d0:	924024c6 	and	x6, x6, #0x3ff
 8d4:	b8657885 	ldr	w5, [x4, x5, lsl #2]
 8d8:	b8677887 	ldr	w7, [x4, x7, lsl #2]
 8dc:	b8637883 	ldr	w3, [x4, x3, lsl #2]
 8e0:	b8667881 	ldr	w1, [x4, x6, lsl #2]
 8e4:	0b0700a5 	add	w5, w5, w7
 8e8:	0b010063 	add	w3, w3, w1
 8ec:	0b050063 	add	w3, w3, w5
 8f0:	0b030000 	add	w0, w0, w3
 8f4:	eb02011f 	cmp	x8, x2
 8f8:	54fffe01 	b.ne	8b8 <window+0x18>  // b.any
 8fc:	d65f03c0 	ret
// clang
0000000000000758 <window>:
 758:	aa1f03e8 	mov	x8, xzr
 75c:	90000109 	adrp	x9, 20000 <__libc_start_main@GLIBC_2.34>
 760:	91010129 	add	x9, x9, #0x40
 764:	8b08080a 	add	x10, x0, x8, lsl #2
 768:	f10ff11f 	cmp	x8, #0x3fc
 76c:	91001108 	add	x8, x8, #0x4
 770:	2940314b 	ldp	w11, w12, [x10]
 774:	2941294d 	ldp	w13, w10, [x10, #8]
 778:	9240256b 	and	x11, x11, #0x3ff
 77c:	9240258c 	and	x12, x12, #0x3ff
 780:	924025ad 	and	x13, x13, #0x3ff
 784:	b86b792b 	ldr	w11, [x9, x11, lsl #2]
 788:	b86c792c 	ldr	w12, [x9, x12, lsl #2]
 78c:	b86d792d 	ldr	w13, [x9, x13, lsl #2]
 790:	9240254a 	and	x10, x10, #0x3ff
 794:	0b01016b 	add	w11, w11, w1
 798:	b86a792a 	ldr	w10, [x9, x10, lsl #2]
 79c:	0b0d018c 	add	w12, w12, w13
 7a0:	0b0c016b 	add	w11, w11, w12
 7a4:	0b0a0161 	add	w1, w11, w10
 7a8:	54fffde3 	b.cc	764 <window+0xc>  // b.lo, b.ul, b.last
 7ac:	2a0103e0 	mov	w0, w1
 7b0:	d65f03c0 	ret
// all
0000000000000758 <window>:
 758:	aa1f03eb 	mov	x11, xzr
 75c:	2a1f03e8 	mov	w8, wzr
 760:	2a1f03e9 	mov	w9, wzr
 764:	2a1f03ea 	mov	w10, wzr
 768:	9000010c 	adrp	x12, 20000 <__libc_start_main@GLIBC_2.34>
 76c:	9101018c 	add	x12, x12, #0x40
 770:	8b0b080d 	add	x13, x0, x11, lsl #2
 774:	f10ff17f 	cmp	x11, #0x3fc
 778:	9100116b 	add	x11, x11, #0x4
 77c:	29403dae 	ldp	w14, w15, [x13]
 780:	294135b0 	ldp	w16, w13, [x13, #8]
 784:	924025ce 	and	x14, x14, #0x3ff
 788:	924025ef 	and	x15, x15, #0x3ff
 78c:	92402610 	and	x16, x16, #0x3ff
 790:	924025ad 	and	x13, x13, #0x3ff
 794:	b86e798e 	ldr	w14, [x12, x14, lsl #2]
 798:	b86f798f 	ldr	w15, [x12, x15, lsl #2]
 79c:	b8707990 	ldr	w16, [x12, x16, lsl #2]
 7a0:	b86d798d 	ldr	w13, [x12, x13, lsl #2]
 7a4:	0b0e0021 	add	w1, w1, w14
 7a8:	0b0f0108 	add	w8, w8, w15
 7ac:	0b100129 	add	w9, w9, w16
 7b0:	0b0d014a 	add	w10, w10, w13
 7b4:	54fffde3 	b.cc	770 <window+0x18>  // b.lo, b.ul, b.last
 7b8:	0b080028 	add	w8, w1, w8
 7bc:	0b0a0129 	add	w9, w9, w10
 7c0:	0b090100 	add	w0, w8, w9
 7c4:	d65f03c0 	ret
