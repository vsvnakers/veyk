target triple = "aarch64-unknown-linux-gnu"

define i32 @rotation(ptr %a, ptr %b, i32 %shift, i32 %initial) #0 {
entry:
  br label %body
body:
  %i = phi i64 [ 0, %entry ], [ %inc, %body ]
  %s = phi i32 [ %initial, %entry ], [ %next, %body ]
  %low = trunc i64 %i to i32
  %j = add i32 %shift, %low
  %mask = and i32 %j, 1023
  %idx = zext i32 %mask to i64
  %pa = getelementptr i32, ptr %a, i64 %i
  %pb = getelementptr i32, ptr %b, i64 %idx
  %x = load i32, ptr %pa, align 4
  %y = load i32, ptr %pb, align 4
  %prod = mul i32 %x, %y
  %next = add i32 %s, %prod
  %inc = add nuw nsw i64 %i, 1
  %done = icmp eq i64 %inc, 1024
  br i1 %done, label %exit, label %body
exit:
  %out = phi i32 [ %next, %body ]
  ret i32 %out
}

attributes #0 = { nounwind "target-features"="+neon" }
