find_package(Python3 3.9 REQUIRED COMPONENTS Interpreter)

add_executable(veyk_options_test OptionsTest.cpp)
target_link_libraries(veyk_options_test PRIVATE veyk_driver)
add_test(NAME driver.options COMMAND veyk_options_test)
set_tests_properties(driver.options PROPERTIES LABELS driver)

function(veyk_case group name)
  add_test(NAME ${group}.${name}
    COMMAND "${Python3_EXECUTABLE}" -B "${CMAKE_CURRENT_SOURCE_DIR}/driver.py"
            "$<TARGET_FILE:veyk>" "DriverTests.test_${name}")
  set_tests_properties(${group}.${name} PROPERTIES LABELS "${group}" TIMEOUT 60)
endfunction()

foreach(case help_version pass_controls invalid_options missing_compiler recursive_compiler
             dry_run argv_boundaries xlinker child_status language_probe failed_outputs child_signal spawn_failure)
  veyk_case(driver ${case})
endforeach()

option(VEYK_TEST_HOST "Test compiling and running host programs" ON)
if(VEYK_TEST_HOST)
  if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    veyk_case(host linker_depfile)
  endif()
  foreach(case doctor c17 cxx20 phases separate_link multi_file diagnostics
               cmake_consumer depfile failed_link debug_rebuild protect_source external_archive)
    veyk_case(host ${case})
  endforeach()
endif()

option(VEYK_TEST_RV64 "Require the bare-metal RV64 toolchain and QEMU" OFF)
if(VEYK_TEST_RV64)
  find_program(VEYK_QEMU qemu-system-riscv64 REQUIRED)
  find_program(VEYK_READELF NAMES riscv64-unknown-elf-readelf readelf REQUIRED)
  add_test(NAME rv64.virt
    COMMAND "${Python3_EXECUTABLE}" -B "${CMAKE_CURRENT_SOURCE_DIR}/rv64/virt.py"
            "$<TARGET_FILE:veyk>" "${VEYK_QEMU}" "${VEYK_READELF}")
  set_tests_properties(rv64.virt PROPERTIES LABELS rv64 TIMEOUT 60)
endif()

if(VEYK_ENABLE_LLVM)
  foreach(pass ssa fold algebra cfg cse load dce licm reduce)
    add_test(NAME ir.${pass}
      COMMAND "${Python3_EXECUTABLE}" -B "${CMAKE_CURRENT_SOURCE_DIR}/ir/check.py"
              "${LLVM_TOOLS_BINARY_DIR}/opt" "$<TARGET_FILE:VeykPasses>" "${pass}")
    set_tests_properties(ir.${pass} PROPERTIES LABELS ir TIMEOUT 40)
  endforeach()
  if(VEYK_TEST_HOST)
    add_test(NAME ir.differential
      COMMAND "${Python3_EXECUTABLE}" -B "${CMAKE_CURRENT_SOURCE_DIR}/ir/differential.py"
              "$<TARGET_FILE:veyk>")
    set_tests_properties(ir.differential PROPERTIES LABELS ir TIMEOUT 120)
  endif()
endif()

option(VEYK_TEST_PROFILE "Require native Clang PGO runtime and LLD ThinLTO" OFF)
if(VEYK_ENABLE_LLVM AND VEYK_TEST_HOST)
  add_test(NAME v4.ring
    COMMAND "${Python3_EXECUTABLE}" -B "${CMAKE_CURRENT_SOURCE_DIR}/ir/ring.py"
            "$<TARGET_FILE:veyk>" "$<TARGET_FILE:VeykPasses>" "${LLVM_TOOLS_BINARY_DIR}")
  set_tests_properties(v4.ring PROPERTIES LABELS v4 TIMEOUT 120)
  set(v42_checks prefix)
  if(VEYK_TEST_PROFILE)
    list(APPEND v42_checks hot)
  endif()
  foreach(pass IN LISTS v42_checks)
    add_test(NAME v4.${pass}
      COMMAND "${Python3_EXECUTABLE}" -B "${CMAKE_CURRENT_SOURCE_DIR}/ir/v42.py"
              "$<TARGET_FILE:veyk>" "$<TARGET_FILE:VeykPasses>" "${LLVM_TOOLS_BINARY_DIR}" "${pass}")
    set_tests_properties(v4.${pass} PROPERTIES LABELS v4 TIMEOUT 120)
  endforeach()
  set(v41_checks gather)
  if(VEYK_TEST_PROFILE)
    list(APPEND v41_checks coldsize)
  endif()
  foreach(pass IN LISTS v41_checks)
    add_test(NAME v4.${pass}
      COMMAND "${Python3_EXECUTABLE}" -B "${CMAKE_CURRENT_SOURCE_DIR}/ir/v41.py"
              "$<TARGET_FILE:veyk>" "$<TARGET_FILE:VeykPasses>" "${LLVM_TOOLS_BINARY_DIR}" "${pass}")
    set_tests_properties(v4.${pass} PROPERTIES LABELS v4 TIMEOUT 120)
  endforeach()
  set(advanced mem loadlicm inline specialize unroll fuse interchange tile reduction)
  if(VEYK_TEST_PROFILE)
    list(APPEND advanced profile)
  endif()
  foreach(pass IN LISTS advanced)
    add_test(NAME v3.${pass}
      COMMAND "${Python3_EXECUTABLE}" -B "${CMAKE_CURRENT_SOURCE_DIR}/ir/v3.py"
              "$<TARGET_FILE:veyk>" "$<TARGET_FILE:VeykPasses>"
              "${LLVM_TOOLS_BINARY_DIR}" "${pass}")
    set_tests_properties(v3.${pass} PROPERTIES LABELS v3 TIMEOUT 120)
  endforeach()
endif()

if(VEYK_ENABLE_LAB)
  foreach(suite formal hls)
    add_test(NAME lab.${suite}
      COMMAND "${Python3_EXECUTABLE}" -B "${CMAKE_CURRENT_SOURCE_DIR}/lab/check.py"
              "$<TARGET_FILE:veyk>" "${suite}")
    set_tests_properties(lab.${suite} PROPERTIES LABELS lab TIMEOUT 150)
  endforeach()
endif()
