define i32 @reduce_yes(i32 %init, i32 %x) {
entry:
  br label %loop
loop:
  %i = phi i32 [ 0, %entry ], [ %next, %loop ]
  %acc = phi i32 [ %init, %entry ], [ %r, %loop ]
  %v = xor i32 %x, %i
  %a = add i32 %acc, %i
  %r = add i32 %a, %v
  %next = add nuw i32 %i, 1
  %again = icmp ult i32 %next, 16
  br i1 %again, label %loop, label %exit
exit:
  %out = phi i32 [ %r, %loop ]
  ret i32 %out
}

define i32 @reduce_no(i32 %init, i32 %x) {
entry:
  br label %loop
loop:
  %i = phi i32 [ 0, %entry ], [ %next, %loop ]
  %acc = phi i32 [ %init, %entry ], [ %r, %loop ]
  %a = add i32 %acc, %i
  %r = add nsw i32 %a, %x
  %next = add nuw i32 %i, 1
  %again = icmp ult i32 %next, 16
  br i1 %again, label %loop, label %exit
exit:
  ret i32 %r
}
