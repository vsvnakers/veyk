pub fn satmix(v0: s16, v1: s16, v2: s8) -> s16 {
  let v3 = (v0 as s17) - (v1 as s17);
  let v4 = (v3 as s18) + (v2 as s18);
  let v5 = (v4 as s19) + (v3 as s19);
  let z = v5 as s19;
  (if z < s19:-32768 { s19:-32768 } else { if z > s19:32767 { s19:32767 } else { z } }) as s16
}
