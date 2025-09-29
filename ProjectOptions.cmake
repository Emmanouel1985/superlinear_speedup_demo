include(cmake/SystemLink.cmake)
include(cmake/LibFuzzer.cmake)
include(CMakeDependentOption)
include(CheckCXXCompilerFlag)


include(CheckCXXSourceCompiles)


macro(superlinear_speedup_demo_supports_sanitizers)
  if((CMAKE_CXX_COMPILER_ID MATCHES ".*Clang.*" OR CMAKE_CXX_COMPILER_ID MATCHES ".*GNU.*") AND NOT WIN32)

    message(STATUS "Sanity checking UndefinedBehaviorSanitizer, it should be supported on this platform")
    set(TEST_PROGRAM "int main() { return 0; }")

    # Check if UndefinedBehaviorSanitizer works at link time
    set(CMAKE_REQUIRED_FLAGS "-fsanitize=undefined")
    set(CMAKE_REQUIRED_LINK_OPTIONS "-fsanitize=undefined")
    check_cxx_source_compiles("${TEST_PROGRAM}" HAS_UBSAN_LINK_SUPPORT)

    if(HAS_UBSAN_LINK_SUPPORT)
      message(STATUS "UndefinedBehaviorSanitizer is supported at both compile and link time.")
      set(SUPPORTS_UBSAN ON)
    else()
      message(WARNING "UndefinedBehaviorSanitizer is NOT supported at link time.")
      set(SUPPORTS_UBSAN OFF)
    endif()
  else()
    set(SUPPORTS_UBSAN OFF)
  endif()

  if((CMAKE_CXX_COMPILER_ID MATCHES ".*Clang.*" OR CMAKE_CXX_COMPILER_ID MATCHES ".*GNU.*") AND WIN32)
    set(SUPPORTS_ASAN OFF)
  else()
    if (NOT WIN32)
      message(STATUS "Sanity checking AddressSanitizer, it should be supported on this platform")
      set(TEST_PROGRAM "int main() { return 0; }")

      # Check if AddressSanitizer works at link time
      set(CMAKE_REQUIRED_FLAGS "-fsanitize=address")
      set(CMAKE_REQUIRED_LINK_OPTIONS "-fsanitize=address")
      check_cxx_source_compiles("${TEST_PROGRAM}" HAS_ASAN_LINK_SUPPORT)

      if(HAS_ASAN_LINK_SUPPORT)
        message(STATUS "AddressSanitizer is supported at both compile and link time.")
        set(SUPPORTS_ASAN ON)
      else()
        message(WARNING "AddressSanitizer is NOT supported at link time.")
        set(SUPPORTS_ASAN OFF)
      endif()
    else()
      set(SUPPORTS_ASAN ON)
    endif()
  endif()
endmacro()

macro(superlinear_speedup_demo_setup_options)
  option(superlinear_speedup_demo_ENABLE_HARDENING "Enable hardening" ON)
  option(superlinear_speedup_demo_ENABLE_COVERAGE "Enable coverage reporting" OFF)
  cmake_dependent_option(
    superlinear_speedup_demo_ENABLE_GLOBAL_HARDENING
    "Attempt to push hardening options to built dependencies"
    ON
    superlinear_speedup_demo_ENABLE_HARDENING
    OFF)

  superlinear_speedup_demo_supports_sanitizers()

  if(NOT PROJECT_IS_TOP_LEVEL OR superlinear_speedup_demo_PACKAGING_MAINTAINER_MODE)
    option(superlinear_speedup_demo_ENABLE_IPO "Enable IPO/LTO" OFF)
    option(superlinear_speedup_demo_WARNINGS_AS_ERRORS "Treat Warnings As Errors" OFF)
    option(superlinear_speedup_demo_ENABLE_USER_LINKER "Enable user-selected linker" OFF)
    option(superlinear_speedup_demo_ENABLE_SANITIZER_ADDRESS "Enable address sanitizer" OFF)
    option(superlinear_speedup_demo_ENABLE_SANITIZER_LEAK "Enable leak sanitizer" OFF)
    option(superlinear_speedup_demo_ENABLE_SANITIZER_UNDEFINED "Enable undefined sanitizer" OFF)
    option(superlinear_speedup_demo_ENABLE_SANITIZER_THREAD "Enable thread sanitizer" OFF)
    option(superlinear_speedup_demo_ENABLE_SANITIZER_MEMORY "Enable memory sanitizer" OFF)
    option(superlinear_speedup_demo_ENABLE_UNITY_BUILD "Enable unity builds" OFF)
    option(superlinear_speedup_demo_ENABLE_CLANG_TIDY "Enable clang-tidy" OFF)
    option(superlinear_speedup_demo_ENABLE_CPPCHECK "Enable cpp-check analysis" OFF)
    option(superlinear_speedup_demo_ENABLE_PCH "Enable precompiled headers" OFF)
    option(superlinear_speedup_demo_ENABLE_CACHE "Enable ccache" OFF)
  else()
    option(superlinear_speedup_demo_ENABLE_IPO "Enable IPO/LTO" ON)
    option(superlinear_speedup_demo_WARNINGS_AS_ERRORS "Treat Warnings As Errors" ON)
    option(superlinear_speedup_demo_ENABLE_USER_LINKER "Enable user-selected linker" OFF)
    option(superlinear_speedup_demo_ENABLE_SANITIZER_ADDRESS "Enable address sanitizer" ${SUPPORTS_ASAN})
    option(superlinear_speedup_demo_ENABLE_SANITIZER_LEAK "Enable leak sanitizer" OFF)
    option(superlinear_speedup_demo_ENABLE_SANITIZER_UNDEFINED "Enable undefined sanitizer" ${SUPPORTS_UBSAN})
    option(superlinear_speedup_demo_ENABLE_SANITIZER_THREAD "Enable thread sanitizer" OFF)
    option(superlinear_speedup_demo_ENABLE_SANITIZER_MEMORY "Enable memory sanitizer" OFF)
    option(superlinear_speedup_demo_ENABLE_UNITY_BUILD "Enable unity builds" OFF)
    option(superlinear_speedup_demo_ENABLE_CLANG_TIDY "Enable clang-tidy" ON)
    option(superlinear_speedup_demo_ENABLE_CPPCHECK "Enable cpp-check analysis" ON)
    option(superlinear_speedup_demo_ENABLE_PCH "Enable precompiled headers" OFF)
    option(superlinear_speedup_demo_ENABLE_CACHE "Enable ccache" ON)
  endif()

  if(NOT PROJECT_IS_TOP_LEVEL)
    mark_as_advanced(
      superlinear_speedup_demo_ENABLE_IPO
      superlinear_speedup_demo_WARNINGS_AS_ERRORS
      superlinear_speedup_demo_ENABLE_USER_LINKER
      superlinear_speedup_demo_ENABLE_SANITIZER_ADDRESS
      superlinear_speedup_demo_ENABLE_SANITIZER_LEAK
      superlinear_speedup_demo_ENABLE_SANITIZER_UNDEFINED
      superlinear_speedup_demo_ENABLE_SANITIZER_THREAD
      superlinear_speedup_demo_ENABLE_SANITIZER_MEMORY
      superlinear_speedup_demo_ENABLE_UNITY_BUILD
      superlinear_speedup_demo_ENABLE_CLANG_TIDY
      superlinear_speedup_demo_ENABLE_CPPCHECK
      superlinear_speedup_demo_ENABLE_COVERAGE
      superlinear_speedup_demo_ENABLE_PCH
      superlinear_speedup_demo_ENABLE_CACHE)
  endif()

  superlinear_speedup_demo_check_libfuzzer_support(LIBFUZZER_SUPPORTED)
  if(LIBFUZZER_SUPPORTED AND (superlinear_speedup_demo_ENABLE_SANITIZER_ADDRESS OR superlinear_speedup_demo_ENABLE_SANITIZER_THREAD OR superlinear_speedup_demo_ENABLE_SANITIZER_UNDEFINED))
    set(DEFAULT_FUZZER ON)
  else()
    set(DEFAULT_FUZZER OFF)
  endif()

  option(superlinear_speedup_demo_BUILD_FUZZ_TESTS "Enable fuzz testing executable" ${DEFAULT_FUZZER})

endmacro()

macro(superlinear_speedup_demo_global_options)
  if(superlinear_speedup_demo_ENABLE_IPO)
    include(cmake/InterproceduralOptimization.cmake)
    superlinear_speedup_demo_enable_ipo()
  endif()

  superlinear_speedup_demo_supports_sanitizers()

  if(superlinear_speedup_demo_ENABLE_HARDENING AND superlinear_speedup_demo_ENABLE_GLOBAL_HARDENING)
    include(cmake/Hardening.cmake)
    if(NOT SUPPORTS_UBSAN 
       OR superlinear_speedup_demo_ENABLE_SANITIZER_UNDEFINED
       OR superlinear_speedup_demo_ENABLE_SANITIZER_ADDRESS
       OR superlinear_speedup_demo_ENABLE_SANITIZER_THREAD
       OR superlinear_speedup_demo_ENABLE_SANITIZER_LEAK)
      set(ENABLE_UBSAN_MINIMAL_RUNTIME FALSE)
    else()
      set(ENABLE_UBSAN_MINIMAL_RUNTIME TRUE)
    endif()
    message("${superlinear_speedup_demo_ENABLE_HARDENING} ${ENABLE_UBSAN_MINIMAL_RUNTIME} ${superlinear_speedup_demo_ENABLE_SANITIZER_UNDEFINED}")
    superlinear_speedup_demo_enable_hardening(superlinear_speedup_demo_options ON ${ENABLE_UBSAN_MINIMAL_RUNTIME})
  endif()
endmacro()

macro(superlinear_speedup_demo_local_options)
  if(PROJECT_IS_TOP_LEVEL)
    include(cmake/StandardProjectSettings.cmake)
  endif()

  add_library(superlinear_speedup_demo_warnings INTERFACE)
  add_library(superlinear_speedup_demo_options INTERFACE)

  include(cmake/CompilerWarnings.cmake)
  superlinear_speedup_demo_set_project_warnings(
    superlinear_speedup_demo_warnings
    ${superlinear_speedup_demo_WARNINGS_AS_ERRORS}
    ""
    ""
    ""
    "")

  if(superlinear_speedup_demo_ENABLE_USER_LINKER)
    include(cmake/Linker.cmake)
    superlinear_speedup_demo_configure_linker(superlinear_speedup_demo_options)
  endif()

  include(cmake/Sanitizers.cmake)
  superlinear_speedup_demo_enable_sanitizers(
    superlinear_speedup_demo_options
    ${superlinear_speedup_demo_ENABLE_SANITIZER_ADDRESS}
    ${superlinear_speedup_demo_ENABLE_SANITIZER_LEAK}
    ${superlinear_speedup_demo_ENABLE_SANITIZER_UNDEFINED}
    ${superlinear_speedup_demo_ENABLE_SANITIZER_THREAD}
    ${superlinear_speedup_demo_ENABLE_SANITIZER_MEMORY})

  set_target_properties(superlinear_speedup_demo_options PROPERTIES UNITY_BUILD ${superlinear_speedup_demo_ENABLE_UNITY_BUILD})

  if(superlinear_speedup_demo_ENABLE_PCH)
    target_precompile_headers(
      superlinear_speedup_demo_options
      INTERFACE
      <vector>
      <string>
      <utility>)
  endif()

  if(superlinear_speedup_demo_ENABLE_CACHE)
    include(cmake/Cache.cmake)
    superlinear_speedup_demo_enable_cache()
  endif()

  include(cmake/StaticAnalyzers.cmake)
  if(superlinear_speedup_demo_ENABLE_CLANG_TIDY)
    superlinear_speedup_demo_enable_clang_tidy(superlinear_speedup_demo_options ${superlinear_speedup_demo_WARNINGS_AS_ERRORS})
  endif()

  if(superlinear_speedup_demo_ENABLE_CPPCHECK)
    superlinear_speedup_demo_enable_cppcheck(${superlinear_speedup_demo_WARNINGS_AS_ERRORS} "" # override cppcheck options
    )
  endif()

  if(superlinear_speedup_demo_ENABLE_COVERAGE)
    include(cmake/Tests.cmake)
    superlinear_speedup_demo_enable_coverage(superlinear_speedup_demo_options)
  endif()

  if(superlinear_speedup_demo_WARNINGS_AS_ERRORS)
    check_cxx_compiler_flag("-Wl,--fatal-warnings" LINKER_FATAL_WARNINGS)
    if(LINKER_FATAL_WARNINGS)
      # This is not working consistently, so disabling for now
      # target_link_options(superlinear_speedup_demo_options INTERFACE -Wl,--fatal-warnings)
    endif()
  endif()

  if(superlinear_speedup_demo_ENABLE_HARDENING AND NOT superlinear_speedup_demo_ENABLE_GLOBAL_HARDENING)
    include(cmake/Hardening.cmake)
    if(NOT SUPPORTS_UBSAN 
       OR superlinear_speedup_demo_ENABLE_SANITIZER_UNDEFINED
       OR superlinear_speedup_demo_ENABLE_SANITIZER_ADDRESS
       OR superlinear_speedup_demo_ENABLE_SANITIZER_THREAD
       OR superlinear_speedup_demo_ENABLE_SANITIZER_LEAK)
      set(ENABLE_UBSAN_MINIMAL_RUNTIME FALSE)
    else()
      set(ENABLE_UBSAN_MINIMAL_RUNTIME TRUE)
    endif()
    superlinear_speedup_demo_enable_hardening(superlinear_speedup_demo_options OFF ${ENABLE_UBSAN_MINIMAL_RUNTIME})
  endif()

endmacro()
