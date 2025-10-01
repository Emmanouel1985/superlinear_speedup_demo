include(cmake/CPM.cmake)

# Done as a function so that updates to variables like
# CMAKE_CXX_FLAGS don't propagate out to other
# targets
function(superlinear_speedup_demo_setup_dependencies)

  # For each dependency, see if it's
  # already been provided to us by a parent project

  if(NOT TARGET benchmark::benchmark)
    CPMAddPackage(
      NAME 
      benchmark
      GITHUB_REPOSITORY 
      "google/benchmark"
      VERSION
      1.9.4
      OPTIONS 
      "BENCHMARK_ENABLE_TESTING Off"
    )
    if(benchmark_ADDED)
      set_target_properties(benchmark PROPERTIES CXX_STANDARD 20)
    endif()
  endif()

endfunction()
