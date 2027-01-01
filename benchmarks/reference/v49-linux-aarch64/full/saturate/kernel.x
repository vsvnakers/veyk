pub fn saturate(v0: s8, v1: s8, v2: s16) -> s16 { let z = (v0 as s32) * (v1 as s32) + (v2 as s32); (if (z < s32:-32768) { s32:-32768 } else { (if (z > s32:32767) { s32:32767 } else { z }) }) as s16 }
