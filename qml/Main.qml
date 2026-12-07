import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "./components"
import GoalTracker

ApplicationWindow {
    id: app
    width: 500
    height: 500
    visible: true
    title: qsTr("Hello World")
    color: Theme.surface

    property var pageSources: ({
        "dashboard": "./pages/Dashboard.qml",
        "calendar": "./pages/Calendar.qml",
        "goals": "./pages/Goals.qml",
        "settings": "./pages/Settings.qml"
    })

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.px(12)
        spacing: Theme.px(12)

        Sidebar {
            Layout.fillHeight: true

            onPageSelected: function(page) {
                pageLoader.source = pageSources[page]
            }
        }

        Rectangle {
            anchors.margins: Theme.px(12)
            Layout.preferredWidth: Theme.px(1)
            Layout.fillHeight: true
            color: "#C0C0C0"
        }

        Loader {
            id: pageLoader

            Layout.fillWidth: true
            Layout.fillHeight: true

            source: "./pages/Dashboard.qml"
        }
    }
}
