pub fn polynomial(v0: s8, v1: s16) -> s16 {
  let v2 = (v0 as s16) * (v0 as s16);
  let v3 = s3:3;
  let v4 = (v3 as s10) * (v0 as s10);
  let v5 = (v2 as s16) - (v4 as s16);
  let v6 = (v5 as s17) + (v1 as s17);
  let v7 = s4:7;
  let v8 = (v6 as s17) + (v7 as s17);
  v8 as s16
}
