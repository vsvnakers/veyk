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

theorem ranges (v0 : BitVec 8) (v1 : BitVec 8) (v2 : BitVec 8) (v3 : BitVec 8) :
  let x0 : Int := v0.toInt
  let x1 : Int := v1.toInt
  let x2 : Int := v2.toInt
  let x3 : Int := v3.toInt
  let x4 : Int := x0 - x1
  let x5 : Int := x4 * x2
  let x6 : Int := x4 + x3
  let x7 : Int := x5 - x6
  (-128 ≤ x0 ∧ x0 ≤ 127) ∧
  (-128 ≤ x1 ∧ x1 ≤ 127) ∧
  (-128 ≤ x2 ∧ x2 ≤ 127) ∧
  (-128 ≤ x3 ∧ x3 ≤ 127) ∧
  (-255 ≤ x4 ∧ x4 ≤ 255) ∧
  (-32640 ≤ x5 ∧ x5 ≤ 32640) ∧
  (-383 ≤ x6 ∧ x6 ≤ 382) ∧
  (-33022 ≤ x7 ∧ x7 ≤ 33023) := by
  let x0 : Int := v0.toInt
  let x1 : Int := v1.toInt
  let x2 : Int := v2.toInt
  let x3 : Int := v3.toInt
  let x4 : Int := x0 - x1
  let x5 : Int := x4 * x2
  let x6 : Int := x4 + x3
  let x7 : Int := x5 - x6
  have h0 : (-128 ≤ x0 ∧ x0 ≤ 127) := by
    have l := BitVec.le_toInt v0
    have h := BitVec.toInt_lt (x := v0)
    omega
  have h1 : (-128 ≤ x1 ∧ x1 ≤ 127) := by
    have l := BitVec.le_toInt v1
    have h := BitVec.toInt_lt (x := v1)
    omega
  have h2 : (-128 ≤ x2 ∧ x2 ≤ 127) := by
    have l := BitVec.le_toInt v2
    have h := BitVec.toInt_lt (x := v2)
    omega
  have h3 : (-128 ≤ x3 ∧ x3 ≤ 127) := by
    have l := BitVec.le_toInt v3
    have h := BitVec.toInt_lt (x := v3)
    omega
  have h4 : (-255 ≤ x4 ∧ x4 ≤ 255) := by omega
  have h5 : (-32640 ≤ x5 ∧ x5 ≤ 32640) := productBounds h4 h2 (by decide) (by decide) (by decide) (by decide)
  have h6 : (-383 ≤ x6 ∧ x6 ≤ 382) := by omega
  have h7 : (-33022 ≤ x7 ∧ x7 ≤ 33023) := by omega
  exact ⟨h0, h1, h2, h3, h4, h5, h6, h7⟩

def cpp (v0 : BitVec 8) (v1 : BitVec 8) (v2 : BitVec 8) (v3 : BitVec 8) : BitVec 16 :=
  let x4 := (v0.signExtend 32) - (v1.signExtend 32)
  let x5 := (x4.signExtend 32) * (v2.signExtend 32)
  let x6 := (x4.signExtend 32) + (v3.signExtend 32)
  let x7 := (x5.signExtend 32) - (x6.signExtend 32)
  x7.signExtend 16

def rawIR (v0 : BitVec 8) (v1 : BitVec 8) (v2 : BitVec 8) (v3 : BitVec 8) : BitVec 16 :=
  let n0 : BitVec 32 := v0.signExtend 32
  let n1 : BitVec 32 := v1.signExtend 32
  let n2 : BitVec 32 := (n0.signExtend 32) - (n1.signExtend 32)
  let n3 : BitVec 32 := n2.signExtend 32
  let n4 : BitVec 32 := v2.signExtend 32
  let n5 : BitVec 32 := n2.signExtend 32
  let n6 : BitVec 32 := v3.signExtend 32
  let n7 : BitVec 32 := (n3.signExtend 32) * (n4.signExtend 32)
  let n8 : BitVec 32 := (n5.signExtend 32) + (n6.signExtend 32)
  let n9 : BitVec 32 := n7.signExtend 32
  let n10 : BitVec 32 := n8.signExtend 32
  let n11 : BitVec 32 := (n9.signExtend 32) - (n10.signExtend 32)
  let n12 : BitVec 16 := n11.extractLsb' 0 16
  n12

def optIR (v0 : BitVec 8) (v1 : BitVec 8) (v2 : BitVec 8) (v3 : BitVec 8) : BitVec 16 :=
  let n0 : BitVec 9 := v0.signExtend 9
  let n1 : BitVec 9 := v1.signExtend 9
  let n2 : BitVec 9 := (n0.signExtend 9) - (n1.signExtend 9)
  let n3 : BitVec 10 := n2.signExtend 10
  let n4 : BitVec 10 := v3.signExtend 10
  let n5 : BitVec 10 := (n3.signExtend 10) + (n4.signExtend 10)
  let n6 : BitVec 16 := (n2.signExtend 16) * (v2.signExtend 16)
  let n7 : BitVec 16 := n5.signExtend 16
  let n8 : BitVec 16 := (n6.signExtend 16) - (n7.signExtend 16)
  n8

theorem equivalent (v0 : BitVec 8) (v1 : BitVec 8) (v2 : BitVec 8) (v3 : BitVec 8) :
    cpp v0 v1 v2 v3 = rawIR v0 v1 v2 v3 ∧ cpp v0 v1 v2 v3 = optIR v0 v1 v2 v3 := by
  unfold cpp rawIR optIR
  constructor <;> bv_decide (config := {timeout := 30})

#print axioms ranges
#print axioms equivalent
