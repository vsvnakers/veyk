// Keep this translation unit independent of the data generator and timer.
unsigned window(const unsigned *indices, const unsigned *table, unsigned acc) {
  for (unsigned i = 0; i < 1024; i += 4) {
    acc += table[indices[i]];
    acc += table[indices[i + 1]];
    acc += table[indices[i + 2]];
    acc += table[indices[i + 3]];
  }
  return acc;
}
