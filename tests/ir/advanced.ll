define i32 @mem_yes(ptr noalias %p, ptr noalias %q, i32 %x) {
  store i32 %x, ptr %p
  br label %body
body:
  store i32 1, ptr %q
  %result = load i32, ptr %p
  ret i32 %result
}
define i32 @mem_no(ptr %p, ptr %q, i32 %x) {
  store i32 %x, ptr %p
  br label %body
body:
  store i32 1, ptr %q
  %result = load i32, ptr %p
  ret i32 %result
}
define i32 @mem_order(ptr %p, i32 %x) {
  store i32 %x, ptr %p
  fence seq_cst
  %result = load i32, ptr %p
  ret i32 %result
}
define i32 @mem_partial(ptr %p, i32 %x) {
  store i32 %x, ptr %p
  store i8 3, ptr %p
  %result = load i32, ptr %p
  ret i32 %result
}
define i32 @mem_phi(ptr %p, i32 %x, i1 %cond) {
entry:
  store i32 %x, ptr %p
  br i1 %cond, label %lhs, label %exit
lhs:
  store i32 17, ptr %p
  br label %exit
exit:
  %result = load i32, ptr %p
  ret i32 %result
}
define internal i32 @add(i32 %x, i32 %y) {
  %z = add i32 %x, %y
  ret i32 %z
}
define internal i32 @skip(i32 %x) noinline {
  ret i32 %x
}
define i32 @ipo_yes(i32 %x) {
  %p = call i32 @add(i32 %x, i32 3)
  %q = call i32 @add(i32 %p, i32 %x)
  ret i32 %q
}
define i32 @ipo_no(i32 %x) {
  %r = call i32 @skip(i32 %x)
  ret i32 %r
}

define i32 @read_yes(ptr noalias %p, ptr noalias %q) {
entry:
  br label %loop
loop:
  %i = phi i32 [0, %entry], [%next, %loop]
  %v = load i32, ptr %p
  store i32 %i, ptr %q
  %next = add i32 %i, 1
  %more = icmp ult i32 %next, %v
  br i1 %more, label %loop, label %exit
exit:
  ret i32 %next
}
define i32 @read_no(ptr %p, ptr %q) {
entry:
  br label %loop
loop:
  %i = phi i32 [0, %entry], [%next, %loop]
  %v = load i32, ptr %p
  store i32 %i, ptr %q
  %next = add i32 %i, 1
  %more = icmp ult i32 %next, %v
  br i1 %more, label %loop, label %exit
exit:
  ret i32 %next
}

declare void @unknown(ptr)
define i32 @mem_call(ptr %p) {
  %a = load i32, ptr %p
  call void @unknown(ptr %p)
  %b = load i32, ptr %p
  ret i32 %b
}

define i32 @mem_atomic(ptr %p) {
  store i32 1, ptr %p
  %b = load atomic i32, ptr %p acquire, align 4
  ret i32 %b
}

define i32 @mem_volatile(ptr %p) {
  store i32 1, ptr %p
  %b = load volatile i32, ptr %p
  ret i32 %b
}
