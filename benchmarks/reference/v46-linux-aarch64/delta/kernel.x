pub fn delta(v0: u32, v1: u32) -> u32 {
  let v2 = v0 - v1;  // source line 4
  let v4 = u32:3;  // source line 4
  let v5 = v1 >> v4;  // source line 4
  let v6 = v2 ^ v5;  // source line 4
  let v7 = u32:65535;  // source line 5
  let v8 = v6 & v7;  // source line 5
  let v9 = v0 | v1;  // source line 6
  let v10 = v8 + v9;  // source line 6
  let v12 = u32:3;  // source line 6
  let v13 = v8 << v12;  // source line 6
  let v14 = v6 + v13;  // source line 6
  let v15 = v10 ^ v14;  // source line 6
  v15
}
