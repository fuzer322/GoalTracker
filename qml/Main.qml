import QtQuick
import QtQuick.Layouts
import "./components"
import GoalTracker

Window {
    width: 500
    height: 500
    visible: true
    color: Theme.surface
    title: qsTr("Hello World")

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.px(12)
        spacing: Theme.px(12)

        Sidebar {
            Layout.fillHeight: true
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

            source: "pages/DashboardPage.qml"
        }
    }
}
