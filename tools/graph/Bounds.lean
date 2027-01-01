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
