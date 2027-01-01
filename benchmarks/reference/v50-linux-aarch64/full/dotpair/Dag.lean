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

theorem ranges (v0 : BitVec 8) (v1 : BitVec 8) (v2 : BitVec 8) (v3 : BitVec 8) (v4 : BitVec 16) :
  let x0 : Int := v0.toInt
  let x1 : Int := v1.toInt
  let x2 : Int := v2.toInt
  let x3 : Int := v3.toInt
  let x4 : Int := v4.toInt
  let x5 : Int := x0 * x1
  let x6 : Int := x2 * x3
  let x7 : Int := x5 + x6
  let x8 : Int := x7 + x4
  (-128 ≤ x0 ∧ x0 ≤ 127) ∧
  (-128 ≤ x1 ∧ x1 ≤ 127) ∧
  (-128 ≤ x2 ∧ x2 ≤ 127) ∧
  (-128 ≤ x3 ∧ x3 ≤ 127) ∧
  (-32768 ≤ x4 ∧ x4 ≤ 32767) ∧
  (-16256 ≤ x5 ∧ x5 ≤ 16384) ∧
  (-16256 ≤ x6 ∧ x6 ≤ 16384) ∧
  (-32512 ≤ x7 ∧ x7 ≤ 32768) ∧
  (-65280 ≤ x8 ∧ x8 ≤ 65535) := by
  let x0 : Int := v0.toInt
  let x1 : Int := v1.toInt
  let x2 : Int := v2.toInt
  let x3 : Int := v3.toInt
  let x4 : Int := v4.toInt
  let x5 : Int := x0 * x1
  let x6 : Int := x2 * x3
  let x7 : Int := x5 + x6
  let x8 : Int := x7 + x4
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
  have h4 : (-32768 ≤ x4 ∧ x4 ≤ 32767) := by
    have l := BitVec.le_toInt v4
    have h := BitVec.toInt_lt (x := v4)
    omega
  have h5 : (-16256 ≤ x5 ∧ x5 ≤ 16384) := productBounds h0 h1 (by decide) (by decide) (by decide) (by decide)
  have h6 : (-16256 ≤ x6 ∧ x6 ≤ 16384) := productBounds h2 h3 (by decide) (by decide) (by decide) (by decide)
  have h7 : (-32512 ≤ x7 ∧ x7 ≤ 32768) := by omega
  have h8 : (-65280 ≤ x8 ∧ x8 ≤ 65535) := by omega
  exact ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8⟩

def cpp (v0 : BitVec 8) (v1 : BitVec 8) (v2 : BitVec 8) (v3 : BitVec 8) (v4 : BitVec 16) : BitVec 16 :=
  let x5 := (v0.signExtend 32) * (v1.signExtend 32)
  let x6 := (v2.signExtend 32) * (v3.signExtend 32)
  let x7 := (x5.signExtend 32) + (x6.signExtend 32)
  let x8 := (x7.signExtend 32) + (v4.signExtend 32)
  x8.signExtend 16

def rawIR (v0 : BitVec 8) (v1 : BitVec 8) (v2 : BitVec 8) (v3 : BitVec 8) (v4 : BitVec 16) : BitVec 16 :=
  let n0 : BitVec 32 := v0.signExtend 32
  let n1 : BitVec 32 := v1.signExtend 32
  let n2 : BitVec 32 := v2.signExtend 32
  let n3 : BitVec 32 := v3.signExtend 32
  let n4 : BitVec 32 := (n0.signExtend 32) * (n1.signExtend 32)
  let n5 : BitVec 32 := (n2.signExtend 32) * (n3.signExtend 32)
  let n6 : BitVec 32 := n4.signExtend 32
  let n7 : BitVec 32 := n5.signExtend 32
  let n8 : BitVec 32 := (n6.signExtend 32) + (n7.signExtend 32)
  let n9 : BitVec 32 := n8.signExtend 32
  let n10 : BitVec 32 := v4.signExtend 32
  let n11 : BitVec 32 := (n9.signExtend 32) + (n10.signExtend 32)
  let n12 : BitVec 16 := n11.extractLsb' 0 16
  n12

def optIR (v0 : BitVec 8) (v1 : BitVec 8) (v2 : BitVec 8) (v3 : BitVec 8) (v4 : BitVec 16) : BitVec 16 :=
  let n0 : BitVec 16 := (v0.signExtend 16) * (v1.signExtend 16)
  let n1 : BitVec 16 := (v2.signExtend 16) * (v3.signExtend 16)
  let n2 : BitVec 16 := (n0.signExtend 16) + (n1.signExtend 16)
  let n3 : BitVec 16 := (n2.signExtend 16) + (v4.signExtend 16)
  n3

theorem equivalent (v0 : BitVec 8) (v1 : BitVec 8) (v2 : BitVec 8) (v3 : BitVec 8) (v4 : BitVec 16) :
    cpp v0 v1 v2 v3 v4 = rawIR v0 v1 v2 v3 v4 ∧ cpp v0 v1 v2 v3 v4 = optIR v0 v1 v2 v3 v4 := by
  unfold cpp rawIR optIR
  constructor <;> bv_decide (config := {timeout := 30})

#print axioms ranges
#print axioms equivalent
