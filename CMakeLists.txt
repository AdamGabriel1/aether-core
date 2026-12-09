cmake_minimum_required(VERSION 3.20)
project(aether-core VERSION 0.1.0 LANGUAGES C)

set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "" FORCE)
endif()

add_library(aether SHARED
    src/memory.c
    src/context.c
    src/error.c
    src/string.c
    src/array.c
    src/map.c
    src/version.c
)

target_include_directories(aether
    PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
        $<INSTALL_INTERFACE:include>
)

target_compile_definitions(aether PRIVATE AETHER_BUILD_SHARED)

if(MSVC)
    target_compile_options(aether PRIVATE /W4)
else()
    target_compile_options(aether PRIVATE -Wall -Wextra -Wpedantic)
endif()

set_target_properties(aether PROPERTIES
    OUTPUT_NAME aether
    VERSION ${PROJECT_VERSION}
    SOVERSION ${PROJECT_VERSION_MAJOR}
    C_VISIBILITY_PRESET hidden
    VISIBILITY_INLINES_HIDDEN ON
)

# Instalação
include(GNUInstallDirs)
install(TARGETS aether
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
    ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR}
)
install(FILES include/aether.h DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})

enable_testing()
add_subdirectory(tests)
