pub fn overflowed(v0: s8, v1: s8, v2: s16) -> bool { let z = (v0 as s32) * (v1 as s32) + (v2 as s32); ((z < s32:-32768) || (z > s32:32767)) }
