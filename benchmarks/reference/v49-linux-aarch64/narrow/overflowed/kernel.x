pub fn overflowed(v0: s8, v1: s8, v2: s16) -> bool { let z = (v0 as s17) * (v1 as s17) + (v2 as s17); ((z < s17:-32768) || (z > s17:32767)) }
