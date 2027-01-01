def exactMAC (a b : BitVec 8) (c : BitVec 16) : Int := a.toInt * b.toInt + c.toInt

theorem productRange (a b : BitVec 8) :
    -16384 ≤ a.toInt * b.toInt ∧ a.toInt * b.toInt ≤ 16384 := by
  have ha : -128 ≤ a.toInt := BitVec.le_toInt _
  have ha' : a.toInt ≤ 128 := by have h := BitVec.toInt_lt (x := a); omega
  have hb := BitVec.le_toInt b
  have hb' := BitVec.toInt_lt (x := b)
  by_cases p : 0 ≤ b.toInt
  · have h := Int.mul_le_mul_of_nonneg_right ha p
    have h' := Int.mul_le_mul_of_nonneg_right ha' p
    omega
  · have h := Int.mul_le_mul_of_nonpos_right ha (by omega : b.toInt ≤ 0)
    have h' := Int.mul_le_mul_of_nonpos_right ha' (by omega : b.toInt ≤ 0)
    omega

theorem ext8 (a : BitVec 8) (w : Nat) (h : 8 ≤ w) :
    (a.signExtend w).toInt = a.toInt := by
  have lo := BitVec.le_toInt a
  have hi := BitVec.toInt_lt (x := a)
  rw [BitVec.toInt_signExtend, Nat.min_eq_right h, Int.bmod_def]
  split <;> omega

theorem ext16 (a : BitVec 16) (w : Nat) (h : 16 ≤ w) :
    (a.signExtend w).toInt = a.toInt := by
  have lo := BitVec.le_toInt a
  have hi := BitVec.toInt_lt (x := a)
  rw [BitVec.toInt_signExtend, Nat.min_eq_right h, Int.bmod_def]
  split <;> omega

theorem prod16 (a b : BitVec 8) :
    (a.signExtend 16 * b.signExtend 16).toInt = a.toInt * b.toInt := by
  have h := productRange a b
  rw [BitVec.toInt_mul, ext8 a 16 (by decide), ext8 b 16 (by decide), Int.bmod_def]
  split <;> omega

theorem prod17 (a b : BitVec 8) :
    (a.signExtend 17 * b.signExtend 17).toInt = a.toInt * b.toInt := by
  have h := productRange a b
  rw [BitVec.toInt_mul, ext8 a 17 (by decide), ext8 b 17 (by decide), Int.bmod_def]
  split <;> omega

theorem sumRange (a b : BitVec 8) (c : BitVec 16) :
    -49152 ≤ exactMAC a b c ∧ exactMAC a b c ≤ 49151 := by
  have h := productRange a b
  have lo := BitVec.le_toInt c
  have hi := BitVec.toInt_lt (x := c)
  unfold exactMAC
  omega

def overflow (z : Int) : Prop := z < -32768 ∨ 32767 < z

theorem wrap16 (z : Int) (h : -49152 ≤ z ∧ z ≤ 49151) :
    z.bmod (2^16) = (if z < -32768 then z + 65536 else
                     if z > 32767 then z - 65536 else z) := by
  rw [Int.bmod_def]
  split <;> split <;> first | omega | split <;> omega

def rawMAC (v0 v1 : BitVec 8) (v2 : BitVec 16) : BitVec 16 := (((BitVec.signExtend 16 v0) * (BitVec.signExtend 16 v1)) + v2)

def optimized (v0 v1 : BitVec 8) (v2 : BitVec 16) : BitVec 16 := (((BitVec.signExtend 16 v0) * (BitVec.signExtend 16 v1)) + v2)

def hardware (v0 v1 : BitVec 8) (v2 : BitVec 16) : BitVec 16 := ((BitVec.signExtend 16 v0 * BitVec.signExtend 16 v1) + v2)

theorem equivalent (v0 v1 : BitVec 8) (v2 : BitVec 16) :
    rawMAC v0 v1 v2 = optimized v0 v1 v2 ∧
    rawMAC v0 v1 v2 = hardware v0 v1 v2 ∧
    (hardware v0 v1 v2).toInt = (exactMAC v0 v1 v2).bmod (2^16) := by
  have extend : ∀ x : BitVec 16, (x.signExtend 17).toInt = x.toInt :=
    fun x => ext16 x 17 (by decide)
  simp only [← BitVec.toInt_inj, rawMAC, optimized, hardware, exactMAC,
             BitVec.toInt_add, extend, prod16, prod17, and_self]

theorem semantics (v0 v1 : BitVec 8) (v2 : BitVec 16) :
    let z := exactMAC v0 v1 v2
    let y := (hardware v0 v1 v2).toInt
    (y ≠ z ↔ overflow z) ∧
    y = (if z < -32768 then z + 65536 else if z > 32767 then z - 65536 else z) := by
  dsimp only
  rw [(equivalent v0 v1 v2).2.2, wrap16 _ (sumRange v0 v1 v2)]
  unfold overflow
  split <;> first | omega | split <;> omega

#print axioms equivalent
#print axioms semantics
