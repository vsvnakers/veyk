#pragma once

static inline void uart_put(char value) {
  volatile unsigned char *uart = (volatile unsigned char *)0x10000000UL;
  while (!(uart[5] & 0x20)) {
  }
  uart[0] = (unsigned char)value;
}

static inline void print_signature(unsigned value) {
  for (int shift = 28; shift >= 0; shift -= 4)
    uart_put("0123456789abcdef"[(value >> shift) & 15u]);
  uart_put('\n');
}
