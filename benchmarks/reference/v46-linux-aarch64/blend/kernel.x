pub fn blend(v0: u32, v1: u32, v2: u32) -> u32 {
  let v3 = u32:255;  // source line 5
  let v4 = v0 & v3;  // source line 5
  let v5 = u32:255;  // source line 6
  let v6 = v1 & v5;  // source line 6
  let v7 = u32:255;  // source line 7
  let v8 = v2 & v7;  // source line 7
  let v9 = v4 * v6;  // source line 8
  let v11 = u32:4;  // source line 9
  let v12 = v9 >> v11;  // source line 9
  let v13 = u32:255;  // source line 9
  let v14 = v12 & v13;  // source line 9
  let v15 = v14 * v8;  // source line 9
  let v16 = v9 + v15;  // source line 10
  let v18 = u32:5;  // source line 10
  let v19 = v8 << v18;  // source line 10
  let v20 = v16 ^ v19;  // source line 10
  let v21 = v20 + v4;  // source line 10
  v21
}
