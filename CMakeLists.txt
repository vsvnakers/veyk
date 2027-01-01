cmake_minimum_required(VERSION 3.20)
project(Veyk VERSION 0.5.3 LANGUAGES CXX)

if(NOT UNIX)
  message(FATAL_ERROR "Veyk requires a POSIX host (tested on macOS and Linux)")
endif()

set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_library(veyk_driver STATIC
  lib/Driver/Options.cpp
  lib/Driver/Pipeline.cpp
  lib/Driver/Output.cpp
  lib/Driver/Toolchain.cpp
  lib/Target/RV64.cpp
)
target_compile_features(veyk_driver PUBLIC cxx_std_20)
target_include_directories(veyk_driver PUBLIC include)

add_executable(veyk tools/veyk/main.cpp)
target_link_libraries(veyk PRIVATE veyk_driver)
target_compile_definitions(veyk PRIVATE
  VEYK_VERSION="${PROJECT_VERSION}-dev"
  VEYK_BUILD="${CMAKE_SYSTEM_NAME} ${CMAKE_SYSTEM_PROCESSOR}, ${CMAKE_CXX_COMPILER_ID} ${CMAKE_CXX_COMPILER_VERSION}"
)
if(CMAKE_CXX_COMPILER_ID MATCHES "Clang|GNU")
  target_compile_options(veyk_driver PRIVATE -Wall -Wextra -Wpedantic)
  target_compile_options(veyk PRIVATE -Wall -Wextra -Wpedantic)
endif()

# The invocation name selects C++ linking even when CMake passes only .o files.
add_custom_command(TARGET veyk POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E create_symlink "$<TARGET_FILE_NAME:veyk>"
          "$<TARGET_FILE_DIR:veyk>/veyk++"
  BYPRODUCTS "${CMAKE_CURRENT_BINARY_DIR}/veyk++"
  VERBATIM)

include(GNUInstallDirs)
install(TARGETS veyk RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})

install(PROGRAMS "$<TARGET_FILE_DIR:veyk>/veyk++" DESTINATION ${CMAKE_INSTALL_BINDIR})

option(VEYK_ENABLE_LLVM "Build the optional LLVM 18 optimization plugin" OFF)
if(VEYK_ENABLE_LLVM)
  enable_language(C)
  find_package(LLVM REQUIRED CONFIG)
  if(NOT LLVM_VERSION_MAJOR EQUAL 18)
    message(FATAL_ERROR "Veyk requires LLVM 18 and matching Clang")
  endif()
  target_compile_definitions(veyk_driver PRIVATE VEYK_LLVM_BIN="${LLVM_TOOLS_BINARY_DIR}")
  add_library(VeykPasses MODULE
    lib/Transforms/Plugin.cpp
    lib/Transforms/Scalar.cpp
    lib/Transforms/Memory.cpp
    lib/Transforms/Loops.cpp
    lib/CostModel/Reduction.cpp
    lib/Transforms/Nests.cpp
    lib/Transforms/Ring.cpp
    lib/Transforms/Gather.cpp
    lib/Transforms/Prefix.cpp
    lib/Transforms/Edges.cpp
    lib/Transforms/Context.cpp
    lib/Transforms/Hot.cpp
    lib/Transforms/IPO.cpp
  )
  target_compile_options(VeykPasses PRIVATE -Wall -Wextra -Wpedantic)
  target_include_directories(VeykPasses PRIVATE include)
  target_include_directories(VeykPasses SYSTEM PRIVATE ${LLVM_INCLUDE_DIRS})
  target_compile_features(VeykPasses PRIVATE cxx_std_20)
  target_link_libraries(VeykPasses PRIVATE LLVM)
  set_target_properties(VeykPasses PROPERTIES PREFIX "" SUFFIX ".so")
  add_dependencies(veyk VeykPasses)
  install(TARGETS VeykPasses LIBRARY DESTINATION lib/veyk)
endif()

option(VEYK_ENABLE_LAB "Build optional LLVM verification and kernel tools" OFF)
if(VEYK_ENABLE_LAB)
  if(NOT VEYK_ENABLE_LLVM)
    message(FATAL_ERROR "VEYK_ENABLE_LAB requires VEYK_ENABLE_LLVM")
  endif()
  find_package(Clang REQUIRED CONFIG HINTS "${LLVM_DIR}/../clang")
  add_executable(veyk-model lib/HLS/Kernel.cpp lib/HLS/Range.cpp lib/HLS/ReadCpp.cpp lib/HLS/Signed.cpp lib/Formal/ReadIR.cpp)
  target_include_directories(veyk-model SYSTEM PRIVATE ${LLVM_INCLUDE_DIRS} ${CLANG_INCLUDE_DIRS})
  target_compile_features(veyk-model PRIVATE cxx_std_20)
  target_compile_options(veyk-model PRIVATE -Wall -Wextra -Wpedantic)
  target_compile_definitions(veyk-model PRIVATE VEYK_CLANG="${LLVM_TOOLS_BINARY_DIR}/clang++")
  target_link_libraries(veyk-model PRIVATE clang-cpp LLVM)
  target_compile_definitions(veyk PRIVATE VEYK_LAB=1)
  add_dependencies(veyk veyk-model)
  configure_file(tools/lab/veyk-lab.py veyk-lab.py COPYONLY)
  install(TARGETS veyk-model RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
  install(FILES tools/lab/veyk-lab.py DESTINATION ${CMAKE_INSTALL_BINDIR})
endif()

include(CTest)
if(BUILD_TESTING)
  add_subdirectory(tests)
endif()
