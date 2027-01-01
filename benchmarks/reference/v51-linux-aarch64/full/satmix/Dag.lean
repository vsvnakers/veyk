import Std.Tactic.BVDecide

set_option maxHeartbeats 4000000

theorem lineBounds {x a b k lo hi : Int}
    (hx : a ≤ x ∧ x ≤ b)
    (ha : lo ≤ a*k ∧ a*k ≤ hi)
    (hb : lo ≤ b*k ∧ b*k ≤ hi) : lo ≤ x*k ∧ x*k ≤ hi := by
  by_cases h : 0 ≤ k
  · exact ⟨Int.le_trans ha.1 (Int.mul_le_mul_of_nonneg_right hx.1 h),
           Int.le_trans (Int.mul_le_mul_of_nonneg_right hx.2 h) hb.2⟩
  · have h' : k ≤ 0 := by omega
    exact ⟨Int.le_trans hb.1 (Int.mul_le_mul_of_nonpos_right hx.2 h'),
           Int.le_trans (Int.mul_le_mul_of_nonpos_right hx.1 h') ha.2⟩

theorem productBounds {x y a b c d lo hi : Int}
    (hx : a ≤ x ∧ x ≤ b) (hy : c ≤ y ∧ y ≤ d)
    (ac : lo ≤ c*a ∧ c*a ≤ hi) (ad : lo ≤ d*a ∧ d*a ≤ hi)
    (bc : lo ≤ c*b ∧ c*b ≤ hi) (bd : lo ≤ d*b ∧ d*b ≤ hi) :
    lo ≤ x*y ∧ x*y ≤ hi := by
  apply lineBounds hx
  · rw [Int.mul_comm a y]
    exact lineBounds hy ac ad
  · rw [Int.mul_comm b y]
    exact lineBounds hy bc bd

theorem ranges (v0 : BitVec 16) (v1 : BitVec 16) (v2 : BitVec 8) :
  let x0 : Int := v0.toInt
  let x1 : Int := v1.toInt
  let x2 : Int := v2.toInt
  let x3 : Int := x0 - x1
  let x4 : Int := x3 + x2
  let x5 : Int := x4 + x3
  (-32768 ≤ x0 ∧ x0 ≤ 32767) ∧
  (-32768 ≤ x1 ∧ x1 ≤ 32767) ∧
  (-128 ≤ x2 ∧ x2 ≤ 127) ∧
  (-65535 ≤ x3 ∧ x3 ≤ 65535) ∧
  (-65663 ≤ x4 ∧ x4 ≤ 65662) ∧
  (-131198 ≤ x5 ∧ x5 ≤ 131197) := by
  let x0 : Int := v0.toInt
  let x1 : Int := v1.toInt
  let x2 : Int := v2.toInt
  let x3 : Int := x0 - x1
  let x4 : Int := x3 + x2
  let x5 : Int := x4 + x3
  have h0 : (-32768 ≤ x0 ∧ x0 ≤ 32767) := by
    have l := BitVec.le_toInt v0
    have h := BitVec.toInt_lt (x := v0)
    omega
  have h1 : (-32768 ≤ x1 ∧ x1 ≤ 32767) := by
    have l := BitVec.le_toInt v1
    have h := BitVec.toInt_lt (x := v1)
    omega
  have h2 : (-128 ≤ x2 ∧ x2 ≤ 127) := by
    have l := BitVec.le_toInt v2
    have h := BitVec.toInt_lt (x := v2)
    omega
  have h3 : (-65535 ≤ x3 ∧ x3 ≤ 65535) := by omega
  have h4 : (-65663 ≤ x4 ∧ x4 ≤ 65662) := by omega
  have h5 : (-131198 ≤ x5 ∧ x5 ≤ 131197) := by omega
  exact ⟨h0, h1, h2, h3, h4, h5⟩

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


def cpp (v0 : BitVec 16) (v1 : BitVec 16) (v2 : BitVec 8) : BitVec 16 :=
  let x3 := (v0.signExtend 32) - (v1.signExtend 32)
  let x4 := (x3.signExtend 32) + (v2.signExtend 32)
  let x5 := (x4.signExtend 32) + (x3.signExtend 32)
  clamp16 (x5.signExtend 32)

def rawIR (v0 : BitVec 16) (v1 : BitVec 16) (v2 : BitVec 8) : BitVec 16 :=
  let n0 : BitVec 32 := v0.signExtend 32
  let n1 : BitVec 32 := v1.signExtend 32
  let n2 : BitVec 32 := (n0.signExtend 32) - (n1.signExtend 32)
  let n3 : BitVec 32 := n2.signExtend 32
  let n4 : BitVec 32 := v2.signExtend 32
  let n5 : BitVec 32 := (n3.signExtend 32) + (n4.signExtend 32)
  let n6 : BitVec 32 := n5.signExtend 32
  let n7 : BitVec 32 := n2.signExtend 32
  let n8 : BitVec 32 := (n6.signExtend 32) + (n7.signExtend 32)
  let n9 : BitVec 32 := n8.signExtend 32
  let n10 : BitVec 32 := BitVec.ofNat 32 32767
  let n11 : BitVec 32 := BitVec.ofNat 32 4294934528
  let n12 : BitVec 1 := if n10.slt n9 then 1#1 else 0#1
  let n13 : BitVec 32 := BitVec.ofNat 32 32767
  let n14 : BitVec 1 := if n9.slt n11 then 1#1 else 0#1
  let n15 : BitVec 32 := if n12 == 1#1 then n13 else n9
  let n16 : BitVec 32 := BitVec.ofNat 32 4294934528
  let n17 : BitVec 32 := if n14 == 1#1 then n16 else n15
  let n18 : BitVec 16 := n17.extractLsb' 0 16
  n18

def optIR (v0 : BitVec 16) (v1 : BitVec 16) (v2 : BitVec 8) : BitVec 16 :=
  let n0 : BitVec 17 := v0.signExtend 17
  let n1 : BitVec 17 := v1.signExtend 17
  let n2 : BitVec 17 := (n0.signExtend 17) - (n1.signExtend 17)
  let n3 : BitVec 32 := n2.signExtend 32
  let n4 : BitVec 18 := n3.extractLsb' 0 18
  let n5 : BitVec 18 := v2.signExtend 18
  let n6 : BitVec 18 := (n4.signExtend 18) + (n5.signExtend 18)
  let n7 : BitVec 19 := n6.signExtend 19
  let n8 : BitVec 19 := n3.extractLsb' 0 19
  let n9 : BitVec 19 := (n7.signExtend 19) + (n8.signExtend 19)
  let n10 : BitVec 19 := BitVec.ofNat 19 32767
  let n11 : BitVec 19 := BitVec.ofNat 19 491520
  let n12 : BitVec 1 := if n10.slt n9 then 1#1 else 0#1
  let n13 : BitVec 16 := n9.extractLsb' 0 16
  let n14 : BitVec 16 := BitVec.ofNat 16 32767
  let n15 : BitVec 1 := if n9.slt n11 then 1#1 else 0#1
  let n16 : BitVec 16 := if n12 == 1#1 then n14 else n13
  let n17 : BitVec 16 := BitVec.ofNat 16 32768
  let n18 : BitVec 16 := if n15 == 1#1 then n17 else n16
  n18

theorem equivalent (v0 : BitVec 16) (v1 : BitVec 16) (v2 : BitVec 8) :
    cpp v0 v1 v2 = rawIR v0 v1 v2 ∧ cpp v0 v1 v2 = optIR v0 v1 v2 := by
  unfold cpp rawIR optIR clamp16
  constructor <;> bv_decide (config := {timeout := 30})

#print axioms ranges
#print axioms equivalent
