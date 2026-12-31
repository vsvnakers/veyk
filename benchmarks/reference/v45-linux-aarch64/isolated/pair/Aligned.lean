-- Inputs indexed backwards in enabled transitions, latest input at index 1.
def beforeCut (a b : Nat → BitVec 64) : BitVec 32 :=
  let t0 := (a 2)
  let t1 := (b 2)
  let t2 := (((t0).extractLsb' 0 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 0 8).setWidth 8).setWidth 16
  let t3 := (((t0).extractLsb' 8 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 8 8).setWidth 8).setWidth 16
  let t4 := ((t2).setWidth 17).setWidth 17 + ((t3).setWidth 17).setWidth 17
  let t5 := (((t0).extractLsb' 16 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 16 8).setWidth 8).setWidth 16
  let t6 := (((t0).extractLsb' 24 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 24 8).setWidth 8).setWidth 16
  let t7 := ((t5).setWidth 17).setWidth 17 + ((t6).setWidth 17).setWidth 17
  let t8 := ((t4).setWidth 18).setWidth 18 + ((t7).setWidth 18).setWidth 18
  let t9 := (((t0).extractLsb' 32 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 32 8).setWidth 8).setWidth 16
  let t10 := (((t0).extractLsb' 40 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 40 8).setWidth 8).setWidth 16
  let t11 := ((t9).setWidth 17).setWidth 17 + ((t10).setWidth 17).setWidth 17
  let t12 := (((t0).extractLsb' 48 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 48 8).setWidth 8).setWidth 16
  let t13 := (((t0).extractLsb' 56 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 56 8).setWidth 8).setWidth 16
  let t14 := ((t12).setWidth 17).setWidth 17 + ((t13).setWidth 17).setWidth 17
  let t15 := ((t11).setWidth 18).setWidth 18 + ((t14).setWidth 18).setWidth 18
  let t16 := ((t8).setWidth 19).setWidth 19 + ((t15).setWidth 19).setWidth 19
  let t17 := t16
  (t17).setWidth 32

def afterCut (a b : Nat → BitVec 64) : BitVec 32 :=
  let t0 := (a 3)
  let t1 := (b 3)
  let t2 := (((t0).extractLsb' 0 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 0 8).setWidth 8).setWidth 16
  let t3 := (((t0).extractLsb' 8 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 8 8).setWidth 8).setWidth 16
  let t4 := ((t2).setWidth 17).setWidth 17 + ((t3).setWidth 17).setWidth 17
  let t5 := t4
  let t6 := (((t0).extractLsb' 16 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 16 8).setWidth 8).setWidth 16
  let t7 := (((t0).extractLsb' 24 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 24 8).setWidth 8).setWidth 16
  let t8 := ((t6).setWidth 17).setWidth 17 + ((t7).setWidth 17).setWidth 17
  let t9 := t8
  let t10 := ((t5).setWidth 18).setWidth 18 + ((t9).setWidth 18).setWidth 18
  let t11 := (((t0).extractLsb' 32 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 32 8).setWidth 8).setWidth 16
  let t12 := (((t0).extractLsb' 40 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 40 8).setWidth 8).setWidth 16
  let t13 := ((t11).setWidth 17).setWidth 17 + ((t12).setWidth 17).setWidth 17
  let t14 := t13
  let t15 := (((t0).extractLsb' 48 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 48 8).setWidth 8).setWidth 16
  let t16 := (((t0).extractLsb' 56 8).setWidth 8).setWidth 16 * (((t1).extractLsb' 56 8).setWidth 8).setWidth 16
  let t17 := ((t15).setWidth 17).setWidth 17 + ((t16).setWidth 17).setWidth 17
  let t18 := t17
  let t19 := ((t14).setWidth 18).setWidth 18 + ((t18).setWidth 18).setWidth 18
  let t20 := ((t10).setWidth 19).setWidth 19 + ((t19).setWidth 19).setWidth 19
  let t21 := t20
  (t21).setWidth 32

theorem aligned (a b : Nat → BitVec 64) :
    afterCut a b = beforeCut (fun i => a (i + 1)) (fun i => b (i + 1)) := by
  rfl
#print axioms aligned
