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

theorem sumRange (a b : BitVec 8) (c : BitVec 16) :
    -49152 ≤ exactMAC a b c ∧ exactMAC a b c ≤ 49151 := by
  have h := productRange a b
  have lo := BitVec.le_toInt c
  have hi := BitVec.toInt_lt (x := c)
  unfold exactMAC
  omega

def source (v0 v1 : BitVec 8) (v2 : BitVec 16) : Int :=
  let z := v0.toInt * v1.toInt + v2.toInt
  Int.bmod (if (z < (-32768 : Int)) then (-32768 : Int) else (if (z > (32767 : Int)) then (32767 : Int) else z)) 65536

def rawIR (v0 v1 : BitVec 8) (v2 : BitVec 16) : Int :=
  (Int.bmod (if ((Int.bmod ((Int.bmod (v0.toInt * v1.toInt) 4294967296) + v2.toInt) 4294967296) < (-32768 : Int)) then (-32768 : Int) else (if ((Int.bmod ((Int.bmod (v0.toInt * v1.toInt) 4294967296) + v2.toInt) 4294967296) > (32767 : Int)) then (32767 : Int) else (Int.bmod ((Int.bmod (v0.toInt * v1.toInt) 4294967296) + v2.toInt) 4294967296))) 65536)

def optimizedIR (v0 v1 : BitVec 8) (v2 : BitVec 16) : Int :=
  (if ((Int.bmod ((Int.bmod (v0.toInt * v1.toInt) 65536) + v2.toInt) 131072) < (-32768 : Int)) then (-32768 : Int) else (if ((Int.bmod ((Int.bmod (v0.toInt * v1.toInt) 65536) + v2.toInt) 131072) > (32767 : Int)) then (32767 : Int) else (Int.bmod (Int.bmod ((Int.bmod (v0.toInt * v1.toInt) 65536) + v2.toInt) 131072) 65536)))

def contract (v0 v1 : BitVec 8) (v2 : BitVec 16) : Int :=
  let z := exactMAC v0 v1 v2
  if z < -32768 then -32768 else if z > 32767 then 32767 else z

-- C++20 integer promotions. Neither the product nor the sum can overflow int.
theorem defined (v0 v1 : BitVec 8) (v2 : BitVec 16) :
    let p := v0.toInt * v1.toInt
    let z := p + v2.toInt
    (-2147483648) ≤ p ∧ p ≤ 2147483647 ∧ -2147483648 ≤ z ∧ z ≤ 2147483647 := by
  have a := productRange v0 v1
  have b := sumRange v0 v1 v2
  unfold exactMAC at b
  dsimp only
  omega

theorem bridge (v0 v1 : BitVec 8) (v2 : BitVec 16) :
    (source v0 v1 v2 = contract v0 v1 v2) ∧
    (rawIR v0 v1 v2 = contract v0 v1 v2) ∧
    (optimizedIR v0 v1 v2 = contract v0 v1 v2) := by
  have a := productRange v0 v1
  have b := sumRange v0 v1 v2
  unfold exactMAC at b
  have p16 : Int.bmod (v0.toInt * v1.toInt) 65536 = v0.toInt * v1.toInt := by
    rw [Int.bmod_def]
    split <;> omega
  have p17 : Int.bmod (v0.toInt * v1.toInt) 131072 = v0.toInt * v1.toInt := by
    rw [Int.bmod_def]
    split <;> omega
  have p32 : Int.bmod (v0.toInt * v1.toInt) 4294967296 = v0.toInt * v1.toInt := by
    rw [Int.bmod_def]
    split <;> omega
  have s17 : Int.bmod (v0.toInt * v1.toInt + v2.toInt) 131072 = v0.toInt * v1.toInt + v2.toInt := by
    rw [Int.bmod_def]
    split <;> omega
  have s32 : Int.bmod (v0.toInt * v1.toInt + v2.toInt) 4294967296 = v0.toInt * v1.toInt + v2.toInt := by
    rw [Int.bmod_def]
    split <;> omega
  simp only [source, rawIR, optimizedIR, contract, exactMAC, p16, p17, p32, s17, s32]
  split <;> first | decide | split <;> first | decide | (rw [Int.bmod_def]; split <;> omega)

#print axioms defined
#print axioms bridge
