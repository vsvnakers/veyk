// The same promoted result feeds two independently compilable contracts.
extern "C" short satmix(short a, short b, signed char bias) {
  const int delta = a - b;
  const int z = (delta + bias) + delta;
  return static_cast<short>(z < -32768 ? -32768 : (z > 32767 ? 32767 : z));
}

extern "C" bool flagmix(short a, short b, signed char bias) {
  const int delta = a - b;
  const int z = (delta + bias) + delta;
  return z < -32768 || z > 32767;
}

extern "C" short satprod(signed char a, signed char b, signed char c,
                         short bias) {
  const int delta = a - b;
  const int z = delta * c + (bias - delta);
  return static_cast<short>(z < -32768 ? -32768 : (z > 32767 ? 32767 : z));
}

extern "C" bool flagprod(signed char a, signed char b, signed char c,
                         short bias) {
  const int delta = a - b;
  const int z = delta * c + (bias - delta);
  return z < -32768 || z > 32767;
}
