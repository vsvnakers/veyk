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

foreach(case help_version invalid_options missing_compiler recursive_compiler
             dry_run argv_boundaries child_status language_probe failed_outputs child_signal spawn_failure)
  veyk_case(driver ${case})
endforeach()

option(VEYK_TEST_HOST "Test compiling and running host programs" ON)
if(VEYK_TEST_HOST)
  foreach(case doctor c17 cxx20 phases separate_link diagnostics cmake_consumer depfile failed_link debug_rebuild protect_source external_archive)
    veyk_case(host ${case})
  endforeach()
endif()
