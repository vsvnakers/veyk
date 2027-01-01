pub fn flagmix(v0: s16, v1: s16, v2: s8) -> bool {
  let v3 = (v0 as s32) - (v1 as s32);
  let v4 = (v3 as s32) + (v2 as s32);
  let v5 = (v4 as s32) + (v3 as s32);
  let z = v5 as s32;
  (z < s32:-32768) || (z > s32:32767)
}
