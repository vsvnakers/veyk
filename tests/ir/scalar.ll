define i32 @ssa_yes(i1 %flag, i32 %x) {
entry:
  %p = alloca i32
  store i32 9, ptr %p
  br i1 %flag, label %a, label %join
a:
  store i32 %x, ptr %p
  br label %join
join:
  %v = load i32, ptr %p
  ret i32 %v
}

define i32 @ssa_no(i32 %x) {
  %p = alloca i32
  store volatile i32 %x, ptr %p
  %v = load i32, ptr %p
  ret i32 %v
}

define i8 @fold_yes() {
  %x = add i8 120, 120
  %y = mul i8 %x, 3
  ret i8 %y
}

define i8 @fold_no() {
  %x = add nsw i8 120, 120
  %y = shl i8 1, 8
  %z = xor i8 %x, %y
  ret i8 %z
}

define i32 @algebra_yes(i32 %x) {
  %a = add i32 %x, 0
  %b = mul i32 8, %a
  ret i32 %b
}

define i32 @algebra_no(i32 %x) {
  %a = sub i32 0, %x
  %b = mul nuw i32 %a, 8
  ret i32 %b
}

define i32 @cfg_yes(i32 %x) {
entry:
  br i1 false, label %end, label %body
body:
  br label %end
end:
  %r = phi i32 [ 0, %entry ], [ %x, %body ]
  ret i32 %r
}

define i32 @cfg_no(i1 %flag) {
  br i1 %flag, label %left, label %right
left:
  ret i32 1
right:
  ret i32 2
}

define i32 @cse_yes(i32 %x, i32 %y) {
  %a = mul i32 %x, %y
  br label %tail
tail:
  %b = mul i32 %y, %x
  %c = sub i32 %a, %b
  ret i32 %c
}

define i32 @cse_no(i1 %flag, i32 %x, i32 %y) {
  br i1 %flag, label %left, label %right
left:
  %a = mul i32 %x, %y
  ret i32 %a
right:
  %b = mul i32 %y, %x
  %c = mul nsw i32 %y, %x
  %d = sub i32 %b, %c
  ret i32 %d
}

define i32 @load_yes(ptr %p, i32 %x) {
  store i32 %x, ptr %p
  %a = load i32, ptr %p
  %b = load i32, ptr %p
  %c = add i32 %a, %b
  ret i32 %c
}

declare void @escape(ptr)
define i32 @load_no(ptr %p, ptr %q) {
  %a = load i32, ptr %p
  store i32 0, ptr %q
  %b = load i32, ptr %p
  fence seq_cst
  %c = load i32, ptr %p
  %d = load atomic i32, ptr %p acquire, align 4
  %e = load i32, ptr %p
  call void @escape(ptr %p)
  %f = load i32, ptr %p
  %g = load volatile i32, ptr %p
  ret i32 %g
}

define i32 @dce_yes(i32 %x) {
  %a = mul i32 %x, 17
  %b = add i32 %a, 9
  ret i32 %x
}

define void @dce_no(ptr %p) {
  %v = load volatile i32, ptr %p
  call void @escape(ptr %p)
  ret void
}

define i32 @licm_yes(i32 %x, i32 %y) {
entry:
  br label %loop
loop:
  %i = phi i32 [ 0, %entry ], [ %next, %loop ]
  %factor = mul i32 %x, %y
  %next = add i32 %i, 1
  %again = icmp ult i32 %next, %factor
  br i1 %again, label %loop, label %exit
exit:
  ret i32 %next
}

define i32 @licm_no(i32 %x) {
entry:
  br label %loop
loop:
  %i = phi i32 [ 0, %entry ], [ %next, %loop ]
  %factor = mul i32 %i, %x
  %next = add i32 %i, 1
  %again = icmp ult i32 %next, %factor
  br i1 %again, label %loop, label %exit
exit:
  ret i32 %next
}
