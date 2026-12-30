#include <iostream>

extern "C" int answer();

int main() { std::cout << answer() << '\n'; }
