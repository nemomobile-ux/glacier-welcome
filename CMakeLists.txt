cmake_minimum_required(VERSION 3.6.0)

project(glacier-welcome
	VERSION 0.1
	DESCRIPTION "The Glacier welcome screen")

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

set(CMAKE_INCLUDE_CURRENT_DIR ON)

include(FeatureSummary)
include(GNUInstallDirs)
include(FindPkgConfig)

set(CMAKE_INSTALL_PREFIX /usr)
set(QT_MIN_VERSION "6.0.0")
find_package(Qt6 COMPONENTS Gui Qml Quick DBus LinguistTools REQUIRED)
find_package(Glacier 0.9.0 COMPONENTS App REQUIRED)

option(BUILD_TESTS "Build tests" OFF)

add_subdirectory(src)
if(BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()

# Translations
file(GLOB TS_FILES translations/*.ts)
qt_add_translation(QM_FILES ${TS_FILES})
add_custom_target(translations DEPENDS ${QM_FILES})
add_dependencies(glacier-welcome translations)

install(FILES ${QM_FILES}
    DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/glacier-welcome/translations)

configure_file(data/glacier-welcome-helper.service.in glacier-welcome-helper.service @ONLY)
configure_file(data/org.glacier.Welcome.service.in org.glacier.Welcome.service @ONLY)

install(FILES data/glacier-welcome.service data/glacier-welcome-cleanup.service
    DESTINATION ${CMAKE_INSTALL_PREFIX}/lib/systemd/user)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/glacier-welcome-helper.service
    DESTINATION ${CMAKE_INSTALL_PREFIX}/lib/systemd/system)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/org.glacier.Welcome.service
    DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/dbus-1/system-services)
install(FILES data/org.glacier.Welcome.conf
    DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/dbus-1/system.d)
