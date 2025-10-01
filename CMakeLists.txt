cmake_minimum_required(VERSION 3.21)

# This template attempts to be "fetch_content"-able
# so that it works well with tools like CPM or other
# manual dependency management

# Only set the cxx_standard if it is not set by someone else
if (NOT DEFINED CMAKE_CXX_STANDARD)
  set(CMAKE_CXX_STANDARD 23)
endif()

# strongly encouraged to enable this globally to avoid conflicts between
# -Wpedantic being enabled and -std=c++20 and -std=gnu++20 for example
# when compiling with PCH enabled
set(CMAKE_CXX_EXTENSIONS OFF)

# Set the project name and language
project(
  superlinear_speedup_demo
  VERSION 0.0.1
  DESCRIPTION ""
  HOMEPAGE_URL "https://github.com/Emmanouel1985/superlinear_speedup_demo"
  LANGUAGES CXX C)

include(cmake/PreventInSourceBuilds.cmake)
include(ProjectOptions.cmake)


superlinear_speedup_demo_setup_options()

superlinear_speedup_demo_global_options()
include(Dependencies.cmake)
superlinear_speedup_demo_setup_dependencies()

superlinear_speedup_demo_local_options()

# don't know if this should be set globally from here or not...
set(CMAKE_CXX_VISIBILITY_PRESET hidden)

set(GIT_SHA
    "Unknown"
    CACHE STRING "SHA this build was generated from")
string(
  SUBSTRING "${GIT_SHA}"
            0
            8
            GIT_SHORT_SHA)

target_compile_features(superlinear_speedup_demo_options INTERFACE cxx_std_${CMAKE_CXX_STANDARD})

add_library(superlinear_speedup_demo::superlinear_speedup_demo_options ALIAS superlinear_speedup_demo_options)
add_library(superlinear_speedup_demo::superlinear_speedup_demo_warnings ALIAS superlinear_speedup_demo_warnings)

#add_library(superlinear_speedup_demo::superlinear_speedup_demo_options INTERFACE IMPORTED)
#add_library(superlinear_speedup_demo::superlinear_speedup_demo_warnings INTERFACE IMPORTED)

# Adding the src:
add_subdirectory(src)

# Don't even look at tests if we're not top level
if(NOT PROJECT_IS_TOP_LEVEL)
  return()
endif()

# If MSVC is being used, and ASAN is enabled, we need to set the debugger environment
# so that it behaves well with MSVC's debugger, and we can run the target from visual studio
if(MSVC)
  get_all_installable_targets(all_targets)
  message("all_targets=${all_targets}")
  set_target_properties(${all_targets} PROPERTIES VS_DEBUGGER_ENVIRONMENT "PATH=$(VC_ExecutablePath_x64);%PATH%")
endif()
