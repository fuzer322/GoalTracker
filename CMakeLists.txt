cmake_minimum_required(VERSION 3.16)

project(GoalTracker VERSION 0.1 LANGUAGES CXX)

set(CMAKE_AUTOMOC ON)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.12 COMPONENTS Quick QuickControls2 Core Svg Sql Gui REQUIRED)

qt_policy(SET QTP0001 NEW)
qt_policy(SET QTP0004 NEW)

qt_add_executable(appGoalTracker
    main.cpp
)

set_source_files_properties(
    qml/styles/Theme.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE
)

file(GLOB FONT_FILES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/qml/styles/fonts/*.ttf"
    "${CMAKE_CURRENT_SOURCE_DIR}/qml/styles/fonts/*.otf"
)

file(GLOB SVG_FILES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/qml/styles/svg/*.svg"
)

foreach(FONT ${FONT_FILES})
    get_filename_component(FONT_NAME "${FONT}" NAME)
    set_source_files_properties(${FONT} PROPERTIES
        QT_RESOURCE_ALIAS "fonts/${FONT_NAME}"
    )
endforeach()

foreach(SVG ${SVG_FILES})
    get_filename_component(SVG_NAME "${SVG}" NAME)
    set_source_files_properties(${SVG} PROPERTIES
        QT_RESOURCE_ALIAS "svg/${SVG_NAME}"
    )
endforeach()

qt_add_qml_module(appGoalTracker
    URI GoalTracker
    VERSION 1.0
    RESOURCE_PREFIX /
    IMPORTS
        QtQuick
        QtQuick.Controls
        QtQuick.Layouts
        QtCore
    SOURCES
        src/SettingsManager.h
        src/SettingsManager.cpp
        src/ReminderManager.h
        src/ReminderManager.cpp
        src/DatabaseManager.h
        src/DatabaseManager.cpp
        src/GoalModel.h
        src/GoalModel.cpp
    QML_FILES
        qml/Main.qml
        qml/pages/AppPage.qml
        qml/pages/Dashboard.qml
        qml/pages/Goals.qml
        qml/pages/GoalEditor.qml
        qml/pages/Settings.qml
        qml/pages/ThemesPage.qml
        qml/pages/Calendar.qml
        qml/pages/WeekCalendar.qml
        qml/styles/Theme.qml
        qml/styles/ThemePresets.qml
        qml/components/AppIcon.qml
        qml/components/Sidebar.qml
        qml/components/Checkbox.qml
        qml/components/NavButton.qml
        qml/components/ConfirmDialog.qml
        qml/components/GoalCompletedDialog.qml
        qml/components/TaskReminderDialog.qml
        qml/components/ToastNotification.qml
        qml/components/DateTimeField.qml
        qml/components/HexColorField.qml
        qml/components/Divider.qml
        qml/components/GoalCard.qml
        qml/components/But.qml
        qml/components/SectionCard.qml
        qml/components/CalendarTaskCard.qml
        qml/components/ThemeCard.qml
        qml/components/Surface.qml
        qml/components/Label.qml
        qml/components/Slider.qml
        qml/components/ProgressBar.qml
        qml/components/TaskPreview.qml
        qml/components/TextArea.qml
        qml/components/TextField.qml
        qml/components/ComboBox.qml
        qml/components/Switch.qml
        qml/components/ActionMenu.qml
        qml/components/SortControl.qml
    RESOURCES
        README.md
        ${FONT_FILES}
        ${SVG_FILES}
)

# Qt for iOS sets MACOSX_BUNDLE_GUI_IDENTIFIER automatically since Qt 6.1.
# If you are developing for iOS or macOS you should consider setting an
# explicit, fixed bundle identifier manually though.
set_target_properties(appGoalTracker PROPERTIES
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
)

target_link_libraries(appGoalTracker
    PRIVATE
        Qt6::Quick
        Qt6::QuickControls2
        Qt6::Core
        Qt6::Sql
        Qt6::Gui
)

target_include_directories(appGoalTracker PRIVATE src)


include(GNUInstallDirs)
install(TARGETS appGoalTracker
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR})