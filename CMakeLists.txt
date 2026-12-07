cmake_minimum_required(VERSION 3.16)

project(GoalTracker VERSION 0.1 LANGUAGES CXX)

set(CMAKE_AUTOMOC ON)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.2 COMPONENTS Quick REQUIRED)

qt_add_executable(appGoalTracker
    main.cpp
)

set_source_files_properties(
    qml/styles/Theme.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE
)

file(GLOB FONT_FILES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/qml/styles/fonts/*.ttf"
)

qt_add_qml_module(appGoalTracker
    URI GoalTracker
    VERSION 1.0
    QML_FILES qml/Main.qml
    qml/pages/Dashboard.qml
    qml/pages/Goals.qml
    qml/pages/Calendar.qml
    qml/pages/Settings.qml
    qml/styles/Theme.qml
    qml/components/Sidebar.qml
    qml/components/NavButton.qml
    RESOURCES README.md
)

foreach(FONT ${FONT_FILES})
    get_filename_component(FONT_NAME "${FONT}" NAME)
    set_source_files_properties(${FONT} PROPERTIES
        QT_RESOURCE_ALIAS "${FONT_NAME}"
    )
endforeach()

qt_add_resources(appGoalTracker "app_fonts"
    PREFIX "/fonts"
    FILES ${FONT_FILES}
)

# Qt for iOS sets MACOSX_BUNDLE_GUI_IDENTIFIER automatically since Qt 6.1.
# If you are developing for iOS or macOS you should consider setting an
# explicit, fixed bundle identifier manually though.
set_target_properties(appGoalTracker PROPERTIES
    #    MACOSX_BUNDLE_GUI_IDENTIFIER com.example.appGoalTracker
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
)

target_link_libraries(appGoalTracker
    PRIVATE Qt6::Quick)

include(GNUInstallDirs)
install(TARGETS appGoalTracker
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR})
