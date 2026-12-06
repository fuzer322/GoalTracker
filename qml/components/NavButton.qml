import QtQuick
import GoalTracker

Rectangle {
    id: root

    property string text: "Раздел"
    property string icon: ""
    property bool selected: false

    implicitHeight: Theme.px(42)
    implicitWidth: Theme.px(200)
    radius: Theme.px(8)

    color: selected ? Theme.accent : "transparent"

    Row {
        anchors.fill: parent
        anchors.leftMargin: Theme.px(12)
        anchors.rightMargin: Theme.px(12)
        spacing: Theme.px(10)

        Text {
            text: root.icon
            color: Theme.fontColor
            font.pixelSize: Theme.px(18)
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: root.text
            color: Theme.fontColor
            font.pixelSize: Theme.px(14)
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
