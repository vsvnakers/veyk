pub fn polynomial(v0: s8, v1: s16) -> s16 {
  let v2 = (v0 as s32) * (v0 as s32);
  let v3 = s32:3;
  let v4 = (v3 as s32) * (v0 as s32);
  let v5 = (v2 as s32) - (v4 as s32);
  let v6 = (v5 as s32) + (v1 as s32);
  let v7 = s32:7;
  let v8 = (v6 as s32) + (v7 as s32);
  v8 as s16
}
