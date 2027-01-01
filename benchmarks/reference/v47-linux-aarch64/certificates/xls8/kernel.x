pub fn cascade(v0: u32, v1: u32) -> u32 {
  let v2 = u32:255;  // source line 5
  let v3 = v0 & v2;  // source line 5
  let v4 = u32:255;  // source line 6
  let v5 = v1 & v4;  // source line 6
  let v6 = v3 * v5;  // source line 6
  let v8 = u32:8;  // source line 6
  let v9 = v6 >> v8;  // source line 6
  let v11 = u32:8;  // source line 7
  let v12 = v1 >> v11;  // source line 7
  let v13 = u32:255;  // source line 7
  let v14 = v12 & v13;  // source line 7
  let v15 = v9 * v14;  // source line 7
  let v17 = u32:8;  // source line 7
  let v18 = v15 >> v17;  // source line 7
  let v20 = u32:16;  // source line 8
  let v21 = v1 >> v20;  // source line 8
  let v22 = u32:255;  // source line 8
  let v23 = v21 & v22;  // source line 8
  let v24 = v18 * v23;  // source line 8
  let v26 = u32:8;  // source line 8
  let v27 = v24 >> v26;  // source line 8
  let v29 = u32:24;  // source line 9
  let v30 = v1 >> v29;  // source line 9
  let v31 = v27 * v30;  // source line 9
  let v32 = v31 + v3;  // source line 9
  v32
}
