# Static, so that the tests use the same code
add_library(devicesetup STATIC
    accountrules.cpp
    commandrunner.cpp
    devicesetup.cpp
)
target_include_directories(devicesetup PUBLIC .)
target_link_libraries(devicesetup PUBLIC Qt6::Core)
