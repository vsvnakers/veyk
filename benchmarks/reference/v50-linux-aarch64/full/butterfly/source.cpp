// Shared difference with fan-out and reconvergence.
extern "C" short filter(signed char a, signed char b, signed char c,
                        signed char d) {
  const int delta = a - b;
  const int product = delta * c;
  const int bias = delta + d;
  return static_cast<short>(product - bias);
}

extern "C" short dotpair(signed char a, signed char b, signed char c,
                         signed char d, short bias) {
  const int left = a * b;
  const int right = c * d;
  return static_cast<short>(left + right + bias);
}

extern "C" short butterfly(short a, short b, signed char c) {
  const int x = a + b;
  const int y = a - b;
  return static_cast<short>(x - y * c);
}

extern "C" short polynomial(signed char x, short bias) {
  const int square = x * x;
  const int scaled = 3 * x;
  return static_cast<short>(square - scaled + bias + 7);
}
