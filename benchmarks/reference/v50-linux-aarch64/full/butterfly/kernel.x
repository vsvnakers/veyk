pub fn butterfly(v0: s16, v1: s16, v2: s8) -> s16 {
  let v3 = (v0 as s32) + (v1 as s32);
  let v4 = (v0 as s32) - (v1 as s32);
  let v5 = (v4 as s32) * (v2 as s32);
  let v6 = (v3 as s32) - (v5 as s32);
  v6 as s16
}
