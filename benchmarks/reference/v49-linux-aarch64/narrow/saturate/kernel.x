pub fn saturate(v0: s8, v1: s8, v2: s16) -> s16 { let z = (v0 as s17) * (v1 as s17) + (v2 as s17); (if (z < s17:-32768) { s17:-32768 } else { (if (z > s17:32767) { s17:32767 } else { z }) }) as s16 }
