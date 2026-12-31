; ModuleID = 'before.ll'
source_filename = "before.ll"

define i32 @scale(i32 %x) {
entry:
  %veyk.scale = shl i32 %x, 3
  ret i32 %veyk.scale
}
