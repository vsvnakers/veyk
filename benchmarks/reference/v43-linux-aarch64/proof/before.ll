define i32 @scale(i32 %x) {
entry:
  %a = mul i32 %x, 8
  %b = add i32 %a, 0
  ret i32 %b
}
