find_package(Qt6 COMPONENTS Test REQUIRED)

add_executable(tst_devicesetup tst_devicesetup.cpp fakerunner.h)
target_link_libraries(tst_devicesetup devicesetup Qt6::Test)
add_test(NAME tst_devicesetup COMMAND tst_devicesetup)

find_program(QMLTESTRUNNER qmltestrunner PATHS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)
add_test(NAME tst_inputpanel
    COMMAND ${QMLTESTRUNNER} -platform offscreen -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_inputpanel.qml)
