find_package(Qt6 COMPONENTS Test REQUIRED)

add_executable(tst_setuphelper tst_setuphelper.cpp fakerunner.h)
target_link_libraries(tst_setuphelper setuphelper Qt6::Test)
add_test(NAME tst_setuphelper COMMAND tst_setuphelper)
