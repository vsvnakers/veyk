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

theorem ranges (v0 : BitVec 8) (v1 : BitVec 16) :
  let x0 : Int := v0.toInt
  let x1 : Int := v1.toInt
  let x2 : Int := x0 * x0
  let x3 : Int := 3
  let x4 : Int := x3 * x0
  let x5 : Int := x2 - x4
  let x6 : Int := x5 + x1
  let x7 : Int := 7
  let x8 : Int := x6 + x7
  (-128 ≤ x0 ∧ x0 ≤ 127) ∧
  (-32768 ≤ x1 ∧ x1 ≤ 32767) ∧
  (-16256 ≤ x2 ∧ x2 ≤ 16384) ∧
  (3 ≤ x3 ∧ x3 ≤ 3) ∧
  (-384 ≤ x4 ∧ x4 ≤ 381) ∧
  (-16637 ≤ x5 ∧ x5 ≤ 16768) ∧
  (-49405 ≤ x6 ∧ x6 ≤ 49535) ∧
  (7 ≤ x7 ∧ x7 ≤ 7) ∧
  (-49398 ≤ x8 ∧ x8 ≤ 49542) := by
  let x0 : Int := v0.toInt
  let x1 : Int := v1.toInt
  let x2 : Int := x0 * x0
  let x3 : Int := 3
  let x4 : Int := x3 * x0
  let x5 : Int := x2 - x4
  let x6 : Int := x5 + x1
  let x7 : Int := 7
  let x8 : Int := x6 + x7
  have h0 : (-128 ≤ x0 ∧ x0 ≤ 127) := by
    have l := BitVec.le_toInt v0
    have h := BitVec.toInt_lt (x := v0)
    omega
  have h1 : (-32768 ≤ x1 ∧ x1 ≤ 32767) := by
    have l := BitVec.le_toInt v1
    have h := BitVec.toInt_lt (x := v1)
    omega
  have h2 : (-16256 ≤ x2 ∧ x2 ≤ 16384) := productBounds h0 h0 (by decide) (by decide) (by decide) (by decide)
  have h3 : (3 ≤ x3 ∧ x3 ≤ 3) := by decide
  have h4 : (-384 ≤ x4 ∧ x4 ≤ 381) := productBounds h3 h0 (by decide) (by decide) (by decide) (by decide)
  have h5 : (-16637 ≤ x5 ∧ x5 ≤ 16768) := by omega
  have h6 : (-49405 ≤ x6 ∧ x6 ≤ 49535) := by omega
  have h7 : (7 ≤ x7 ∧ x7 ≤ 7) := by decide
  have h8 : (-49398 ≤ x8 ∧ x8 ≤ 49542) := by omega
  exact ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8⟩

def cpp (v0 : BitVec 8) (v1 : BitVec 16) : BitVec 16 :=
  let x2 := (v0.signExtend 32) * (v0.signExtend 32)
  let x3 := BitVec.ofNat 32 3
  let x4 := (x3.signExtend 32) * (v0.signExtend 32)
  let x5 := (x2.signExtend 32) - (x4.signExtend 32)
  let x6 := (x5.signExtend 32) + (v1.signExtend 32)
  let x7 := BitVec.ofNat 32 7
  let x8 := (x6.signExtend 32) + (x7.signExtend 32)
  x8.signExtend 16

def rawIR (v0 : BitVec 8) (v1 : BitVec 16) : BitVec 16 :=
  let n0 : BitVec 32 := BitVec.ofNat 32 3
  let n1 : BitVec 32 := v0.signExtend 32
  let n2 : BitVec 32 := v0.signExtend 32
  let n3 : BitVec 32 := n0.signExtend 32
  let n4 : BitVec 32 := v0.signExtend 32
  let n5 : BitVec 32 := (n1.signExtend 32) * (n2.signExtend 32)
  let n6 : BitVec 32 := (n3.signExtend 32) * (n4.signExtend 32)
  let n7 : BitVec 32 := n5.signExtend 32
  let n8 : BitVec 32 := n6.signExtend 32
  let n9 : BitVec 32 := (n7.signExtend 32) - (n8.signExtend 32)
  let n10 : BitVec 32 := n9.signExtend 32
  let n11 : BitVec 32 := v1.signExtend 32
  let n12 : BitVec 32 := (n10.signExtend 32) + (n11.signExtend 32)
  let n13 : BitVec 32 := BitVec.ofNat 32 7
  let n14 : BitVec 32 := n12.signExtend 32
  let n15 : BitVec 32 := n13.signExtend 32
  let n16 : BitVec 32 := (n14.signExtend 32) + (n15.signExtend 32)
  let n17 : BitVec 16 := n16.extractLsb' 0 16
  n17

def optIR (v0 : BitVec 8) (v1 : BitVec 16) : BitVec 16 :=
  let n0 : BitVec 11 := v0.signExtend 11
  let n1 : BitVec 9 := n0.extractLsb' 1 9
  let n2 : BitVec 9 := n0.extractLsb' 0 9
  let n3 : BitVec 9 := (n1.signExtend 9) + (n2.signExtend 9)
  let n4 : BitVec 1 := v0.extractLsb' 0 1
  let n5 : BitVec 10 := n3 ++ n4
  let n6 : BitVec 16 := BitVec.ofNat 16 7
  let n7 : BitVec 16 := (v0.signExtend 16) * (v0.signExtend 16)
  let n8 : BitVec 16 := n5.signExtend 16
  let n9 : BitVec 16 := (v1.signExtend 16) + (n6.signExtend 16)
  let n10 : BitVec 16 := (n7.signExtend 16) - (n8.signExtend 16)
  let n11 : BitVec 16 := (n9.signExtend 16) + (n10.signExtend 16)
  n11

theorem equivalent (v0 : BitVec 8) (v1 : BitVec 16) :
    cpp v0 v1 = rawIR v0 v1 ∧ cpp v0 v1 = optIR v0 v1 := by
  unfold cpp rawIR optIR
  constructor <;> bv_decide (config := {timeout := 30})

#print axioms ranges
#print axioms equivalent
