pub fn accumulate(v0: u32, v1: u32, v2: u32) -> u32 {
  let v3 = v0 + v1;  // source line 5
  let v5 = u32:3;  // source line 5
  let v6 = v3 >> v5;  // source line 5
  let v7 = v6 ^ v2;  // source line 6
  let v8 = v7 + v0;  // source line 6
  let v10 = u32:5;  // source line 6
  let v11 = v8 >> v10;  // source line 6
  let v12 = v11 ^ v0;  // source line 7
  let v13 = v12 + v1;  // source line 7
  let v15 = u32:4;  // source line 7
  let v16 = v13 >> v15;  // source line 7
  let v17 = v16 ^ v1;  // source line 8
  let v18 = v17 + v2;  // source line 8
  let v20 = u32:3;  // source line 8
  let v21 = v18 >> v20;  // source line 8
  let v22 = v21 ^ v6;  // source line 9
  let v23 = v22 + v0;  // source line 9
  let v24 = v23 ^ v11;  // source line 9
  v24
}
