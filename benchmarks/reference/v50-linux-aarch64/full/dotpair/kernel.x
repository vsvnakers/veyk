pub fn dotpair(v0: s8, v1: s8, v2: s8, v3: s8, v4: s16) -> s16 {
  let v5 = (v0 as s32) * (v1 as s32);
  let v6 = (v2 as s32) * (v3 as s32);
  let v7 = (v5 as s32) + (v6 as s32);
  let v8 = (v7 as s32) + (v4 as s32);
  v8 as s16
}
