add_executable(aether_tests test_main.c)
target_link_libraries(aether_tests PRIVATE aether)

if(MSVC)
    target_compile_options(aether_tests PRIVATE /W4)
else()
    target_compile_options(aether_tests PRIVATE -Wall -Wextra -Wpedantic)
endif()

add_test(NAME aether_tests COMMAND aether_tests)
