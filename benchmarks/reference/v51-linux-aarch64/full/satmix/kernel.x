pub fn satmix(v0: s16, v1: s16, v2: s8) -> s16 {
  let v3 = (v0 as s32) - (v1 as s32);
  let v4 = (v3 as s32) + (v2 as s32);
  let v5 = (v4 as s32) + (v3 as s32);
  let z = v5 as s32;
  (if z < s32:-32768 { s32:-32768 } else { if z > s32:32767 { s32:32767 } else { z } }) as s16
}
