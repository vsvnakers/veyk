pub fn satprod(v0: s8, v1: s8, v2: s8, v3: s16) -> s16 {
  let v4 = (v0 as s9) - (v1 as s9);
  let v5 = (v4 as s16) * (v2 as s16);
  let v6 = (v3 as s17) - (v4 as s17);
  let v7 = (v5 as s18) + (v6 as s18);
  let z = v7 as s18;
  (if z < s18:-32768 { s18:-32768 } else { if z > s18:32767 { s18:32767 } else { z } }) as s16
}
