cmake_minimum_required(VERSION 3.20)
project(Veyk VERSION 0.1.0 LANGUAGES CXX)

if(NOT UNIX)
  message(FATAL_ERROR "Veyk V0 requires a POSIX host (tested on macOS and Linux)")
endif()

set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_library(veyk_driver STATIC
  lib/Driver/Options.cpp
  lib/Driver/Toolchain.cpp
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

include(GNUInstallDirs)
install(TARGETS veyk RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})

include(CTest)
if(BUILD_TESTING)
  add_subdirectory(tests)
endif()
