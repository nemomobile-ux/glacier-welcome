# Static, so that the tests use the same code
add_library(setuphelper STATIC
    ../common/accountrules.cpp
    commandrunner.cpp
    setuphelper.cpp
    helperservice.cpp
)
target_include_directories(setuphelper PUBLIC . ../common)
target_link_libraries(setuphelper PUBLIC Qt6::Core Qt6::DBus)

add_executable(glacier-welcome-helper main.cpp)
target_link_libraries(glacier-welcome-helper setuphelper)

install(TARGETS glacier-welcome-helper RUNTIME
    DESTINATION ${CMAKE_INSTALL_LIBEXECDIR})
