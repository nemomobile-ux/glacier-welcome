set(PROJECT
    glacier-welcome)

set(SRC
    main.cpp
    welcome.cpp
    timezonesmodel.cpp
    setupclient.cpp
    common/accountrules.cpp
)

set(HEADERS
    welcome.h
    timezonesmodel.h
    setupclient.h
    common/accountrules.h
)

qt_add_resources(RESOURCES qml/${PROJECT}.qrc)

add_executable(${PROJECT} ${SRC} ${HEADERS} ${RESOURCES})

target_include_directories(${PROJECT} PRIVATE common)

target_link_libraries(${PROJECT}
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::DBus
    Glacier::App
)

install(TARGETS ${PROJECT} RUNTIME
    DESTINATION ${CMAKE_INSTALL_BINDIR})

add_subdirectory(helper)
