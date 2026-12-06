import QtQuick
import GoalTracker

Rectangle {
    id: root

    property string icon: ""
    property string text: "Раздел"
    property bool selected: false
    property bool hovered: false
    signal clicked()

    implicitHeight: Theme.px(42)
    implicitWidth: Theme.px(168)
    radius: Theme.px(8)

    color: selected
            ? Theme.accent
            : hovered
              ? Theme.background
              : "transparent"

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true

        onEntered: root.hovered = true
        onExited: root.hovered = false

        onClicked: root.clicked()
    }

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
