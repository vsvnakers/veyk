// All arithmetic is promoted to int before the final C++20 conversion.
extern "C" short mac(signed char a, signed char b, short c) {
  const int z = a * b + c;
  return static_cast<short>(z);
}

extern "C" short saturate(signed char a, signed char b, short c) {
  const int z = a * b + c;
  return static_cast<short>(z < -32768 ? -32768 : (z > 32767 ? 32767 : z));
}

extern "C" bool overflowed(signed char a, signed char b, short c) {
  const int z = a * b + c;
  return z < -32768 || z > 32767;
}
