pub fn satprod(v0: s8, v1: s8, v2: s8, v3: s16) -> s16 {
  let v4 = (v0 as s32) - (v1 as s32);
  let v5 = (v4 as s32) * (v2 as s32);
  let v6 = (v3 as s32) - (v4 as s32);
  let v7 = (v5 as s32) + (v6 as s32);
  let z = v7 as s32;
  (if z < s32:-32768 { s32:-32768 } else { if z > s32:32767 { s32:32767 } else { z } }) as s16
}
