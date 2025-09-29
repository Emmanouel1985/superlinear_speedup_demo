add_executable(intro main.cpp)

target_link_libraries(
  intro
  PRIVATE superlinear_speedum_demo::superlinear_speedum_demo_options
          superlinear_speedum_demo::superlinear_speedum_demo_warnings)

target_link_system_libraries(
  intro
  PRIVATE
          CLI11::CLI11
          fmt::fmt
          spdlog::spdlog
          lefticus::tools
          ftxui::screen
          ftxui::dom
          ftxui::component)

target_include_directories(intro PRIVATE "${CMAKE_BINARY_DIR}/configured_files/include")
