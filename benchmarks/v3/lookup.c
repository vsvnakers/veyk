static unsigned mix(unsigned x, unsigned n) { return x * 33u + (x >> n); }

unsigned lookup(unsigned x) {
  if ((x & 31u) == 0)
    return mix(x, 5) ^ 0xcafeu;
  return mix(x, 7) + 3u;
}
