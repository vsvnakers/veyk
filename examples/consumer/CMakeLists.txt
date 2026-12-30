cmake_minimum_required(VERSION 3.20)
project(VeykConsumer LANGUAGES C CXX)

add_library(arithmetic STATIC value.c)
target_compile_features(arithmetic PRIVATE c_std_17)
add_executable(consumer main.cpp)
target_compile_features(consumer PRIVATE cxx_std_20)
target_link_libraries(consumer PRIVATE arithmetic)
