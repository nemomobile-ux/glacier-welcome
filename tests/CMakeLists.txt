find_package(Qt6 COMPONENTS QuickTest Test REQUIRED)

add_executable(tst_devicesetup tst_devicesetup.cpp fakerunner.h)
target_link_libraries(tst_devicesetup devicesetup Qt6::Test)
add_test(NAME tst_devicesetup COMMAND tst_devicesetup)

# Runs the tst_*.qml files of this directory
add_executable(tst_inputpanel tst_inputpanel.cpp)
target_compile_definitions(tst_inputpanel PRIVATE QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(tst_inputpanel Qt6::QuickTest)
# mock: a fake devicelock daemon client
add_test(NAME tst_inputpanel COMMAND tst_inputpanel -import ${CMAKE_CURRENT_SOURCE_DIR}/mock)
set_tests_properties(tst_inputpanel PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
