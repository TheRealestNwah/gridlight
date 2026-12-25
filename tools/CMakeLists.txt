cmake_minimum_required(VERSION 3.25)
project(gridlight_research_tools LANGUAGES CXX)

find_package(rexglue 0.15.0 EXACT CONFIG REQUIRED)
add_executable(inspect_xex inspect_xex.cpp)
target_compile_features(inspect_xex PRIVATE cxx_std_23)
target_link_libraries(inspect_xex PRIVATE rex::sdk)
rexglue_configure_target(inspect_xex)
