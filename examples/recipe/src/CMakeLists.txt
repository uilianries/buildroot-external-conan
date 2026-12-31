cmake_minimum_required(VERSION 3.15)
project(hello_conan CXX)

find_package(fmt REQUIRED CONFIG)
find_package(flatbuffers REQUIRED CONFIG)
find_package(ZLIB REQUIRED CONFIG)

add_custom_command(
    OUTPUT ${CMAKE_CURRENT_BINARY_DIR}/monster_generated.h
    COMMAND flatbuffers::flatc --cpp -o ${CMAKE_CURRENT_BINARY_DIR} ${CMAKE_CURRENT_SOURCE_DIR}/monster.fbs
    DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/monster.fbs
)

add_executable(hello-conan main.cpp ${CMAKE_CURRENT_BINARY_DIR}/monster_generated.h)
target_compile_features(hello-conan PRIVATE cxx_std_17)
target_include_directories(hello-conan PRIVATE ${CMAKE_CURRENT_BINARY_DIR})
target_link_libraries(hello-conan PRIVATE fmt::fmt flatbuffers::flatbuffers ZLIB::ZLIB)

install(TARGETS hello-conan RUNTIME DESTINATION bin)
