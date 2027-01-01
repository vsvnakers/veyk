pub fn filter(v0: s8, v1: s8, v2: s8, v3: s8) -> s16 {
  let v4 = (v0 as s9) - (v1 as s9);
  let v5 = (v4 as s16) * (v2 as s16);
  let v6 = (v4 as s10) + (v3 as s10);
  let v7 = (v5 as s17) - (v6 as s17);
  v7 as s16
}
