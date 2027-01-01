
def overflow16 (z : BitVec 32) : BitVec 1 :=
  if z.slt (BitVec.ofInt 32 (-32768)) || (BitVec.ofInt 32 32767).slt z then 1#1 else 0#1

def clamp16 (z : BitVec 32) : BitVec 16 :=
  if z.slt (BitVec.ofInt 32 (-32768)) then 32768#16
  else if (BitVec.ofInt 32 32767).slt z then 32767#16
  else z.truncate 16

theorem bounded (z : BitVec 32) :
    (overflow16 z = 1#1 ↔ z.toInt < -32768 ∨ 32767 < z.toInt) ∧
    (clamp16 z).toInt = max (-32768) (min 32767 z.toInt) := by
  have lo : (BitVec.ofInt 32 (-32768)).toInt = -32768 := by decide
  have hi : (BitVec.ofInt 32 32767).toInt = 32767 := by decide
  have fits : overflow16 z = 0#1 → (clamp16 z).signExtend 32 = z := by
    unfold overflow16 clamp16
    bv_decide
  constructor
  · simp [overflow16, BitVec.slt, lo, hi]
    omega
  · by_cases l : z.toInt < -32768
    · have h : clamp16 z = 32768#16 := by simp [clamp16, BitVec.slt, lo, l]
      rw [h, show (32768#16).toInt = -32768 by decide]
      omega
    by_cases r : 32767 < z.toInt
    · have h : clamp16 z = 32767#16 := by simp [clamp16, BitVec.slt, lo, hi, l, r]
      rw [h, show (32767#16).toInt = 32767 by decide]
      omega
    have f : overflow16 z = 0#1 := by simp [overflow16, BitVec.slt, lo, hi, l, r]
    have e := congrArg BitVec.toInt (fits f)
    rw [BitVec.toInt_signExtend_of_le (by decide : 16 ≤ 32)] at e
    omega

#print axioms bounded
