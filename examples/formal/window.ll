target triple = "aarch64-unknown-linux-gnu"
@data = internal global [128 x i32] zeroinitializer
@tab = internal global [32 x i32] zeroinitializer
define void @set(i64 %i, i32 %v) {
  %d = getelementptr [128 x i32], ptr @data, i64 0, i64 %i
  store i32 %v, ptr %d
  %j = and i64 %i, 31
  %t = getelementptr [32 x i32], ptr @tab, i64 0, i64 %j
  store i32 %v, ptr %t
  ret void
}
define internal i32 @fold(ptr %p, i32 %seed) {
entry:
  br label %body
body:
  %i = phi i64 [ 0, %entry ], [ %inc, %body ]
  %s = phi i32 [ %seed, %entry ], [ %sum, %body ]
  %a = getelementptr i32, ptr %p, i64 %i
  %r = load i32, ptr %a
  %m = and i32 %r, 31
  %z = zext i32 %m to i64
  %b = getelementptr [32 x i32], ptr @tab, i64 0, i64 %z
  %v = load i32, ptr %b
  %sum = add i32 %s, %v
  %inc = add i64 %i, 1
  %more = icmp ne i64 %inc, 64
  br i1 %more, label %body, label %exit
exit:
  ret i32 %sum
}
define i32 @query(i32 %seed) {
entry:
  br label %loop
loop:
  %i = phi i32 [ 0, %entry ], [ %next, %loop ]
  %state = phi i32 [ %seed, %entry ], [ %result, %loop ]
  %k = and i32 %state, 63
  %idx = zext i32 %k to i64
  %ptr = getelementptr [128 x i32], ptr @data, i64 0, i64 %idx
  %result = call i32 @fold(ptr %ptr, i32 %state)
  %next = add i32 %i, 1
  %more = icmp ne i32 %next, 513
  br i1 %more, label %loop, label %exit
exit:
  ret i32 %result
}
