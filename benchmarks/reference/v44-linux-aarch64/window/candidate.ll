; ModuleID = 'before.ll'
source_filename = "before.ll"
target datalayout = "e-m:e-i8:8:32-i16:16:32-i64:64-i128:128-n32:64-S128"
target triple = "aarch64-unknown-linux-gnu"

@data = internal global [128 x i32] zeroinitializer
@tab = internal global [32 x i32] zeroinitializer

define void @set(i64 %i, i32 %v) {
  %d = getelementptr [128 x i32], ptr @data, i64 0, i64 %i
  store i32 %v, ptr %d, align 4
  %j = and i64 %i, 31
  %t = getelementptr [32 x i32], ptr @tab, i64 0, i64 %j
  store i32 %v, ptr %t, align 4
  ret void
}

define internal i32 @fold(ptr %p, i32 %seed) {
entry:
  br label %body

body:                                             ; preds = %body, %entry
  %i = phi i64 [ 0, %entry ], [ %inc, %body ]
  %s = phi i32 [ %seed, %entry ], [ %sum, %body ]
  %a = getelementptr i32, ptr %p, i64 %i
  %r = load i32, ptr %a, align 4
  %m = and i32 %r, 31
  %z = zext i32 %m to i64
  %b = getelementptr [32 x i32], ptr @tab, i64 0, i64 %z
  %v = load i32, ptr %b, align 4
  %sum = add i32 %s, %v
  %inc = add i64 %i, 1
  %more = icmp ne i64 %inc, 64
  br i1 %more, label %body, label %exit

exit:                                             ; preds = %body
  ret i32 %sum
}

define i32 @query(i32 %seed) {
entry:
  %veyk.prefix = alloca i32, i64 128, align 4
  br label %veyk.init

veyk.init:                                        ; preds = %entry
  store i32 0, ptr %veyk.prefix, align 4
  br label %veyk.scan

veyk.scan:                                        ; preds = %veyk.scan, %veyk.init
  %0 = phi i64 [ 0, %veyk.init ], [ %11, %veyk.scan ]
  %1 = phi i32 [ 0, %veyk.init ], [ %10, %veyk.scan ]
  %2 = getelementptr [128 x i32], ptr @data, i64 0, i64 %0
  %3 = load i32, ptr %2, align 1
  %4 = freeze i32 %3
  %5 = and i32 %4, 31
  %6 = zext i32 %5 to i64
  %7 = getelementptr [32 x i32], ptr @tab, i64 0, i64 %6
  %8 = load i32, ptr %7, align 1
  %9 = freeze i32 %8
  %10 = add i32 %1, %9
  %11 = add i64 %0, 1
  %12 = getelementptr i32, ptr %veyk.prefix, i64 %11
  store i32 %10, ptr %12, align 4
  %13 = icmp eq i64 %11, 127
  br i1 %13, label %loop, label %veyk.scan

loop:                                             ; preds = %veyk.scan, %loop
  %i = phi i32 [ 0, %veyk.scan ], [ %next, %loop ]
  %state = phi i32 [ %seed, %veyk.scan ], [ %22, %loop ]
  %k = and i32 %state, 63
  %idx = zext i32 %k to i64
  %14 = freeze i64 %idx
  %15 = and i64 %14, 63
  %16 = add i64 %15, 64
  %17 = getelementptr i32, ptr %veyk.prefix, i64 %16
  %18 = load i32, ptr %17, align 4
  %19 = getelementptr i32, ptr %veyk.prefix, i64 %15
  %20 = load i32, ptr %19, align 4
  %21 = sub i32 %18, %20
  %22 = add i32 %state, %21
  %next = add i32 %i, 1
  %more = icmp ne i32 %next, 513
  br i1 %more, label %loop, label %exit

exit:                                             ; preds = %loop
  ret i32 %22
}
