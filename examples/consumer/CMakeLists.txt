cmake_minimum_required(VERSION 3.20)
project(VeykConsumer LANGUAGES C CXX)

add_library(arithmetic STATIC value.c)
if("c_std_17" IN_LIST CMAKE_C_COMPILE_FEATURES)
  target_compile_features(arithmetic PRIVATE c_std_17)
else()
  # CMake 3.20 does not know the c_std_17 feature.
  target_compile_options(arithmetic PRIVATE -std=c17)
endif()
add_executable(consumer main.cpp)
target_compile_features(consumer PRIVATE cxx_std_20)
target_link_libraries(consumer PRIVATE arithmetic)
