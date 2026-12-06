import QtQuick
import "./components"
import GoalTracker

Window {
    width: 500
    height: 500
    visible: true
    color: Theme.surface
    title: qsTr("Hello World")

    Sidebar {
        anchors.fill: parent
        anchors.leftMargin: Theme.px(20)
    }
}
