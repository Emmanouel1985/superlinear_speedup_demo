add_executable(benchmark_demo2 main.cpp)

target_link_libraries(
  benchmark_demo2
  PRIVATE superlinear_speedup_demo::superlinear_speedup_demo_options
          superlinear_speedup_demo::superlinear_speedup_demo_warnings)

target_link_system_libraries(
  benchmark_demo2
  PRIVATE
          benchmark::benchmark)
