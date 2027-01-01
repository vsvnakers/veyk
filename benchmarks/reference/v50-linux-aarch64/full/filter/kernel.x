pub fn filter(v0: s8, v1: s8, v2: s8, v3: s8) -> s16 {
  let v4 = (v0 as s32) - (v1 as s32);
  let v5 = (v4 as s32) * (v2 as s32);
  let v6 = (v4 as s32) + (v3 as s32);
  let v7 = (v5 as s32) - (v6 as s32);
  v7 as s16
}
