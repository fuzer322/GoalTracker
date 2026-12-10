import GoalTracker
import QtQuick.Controls.impl

AbstractButton {
    id: root

    property bool selected: false
    property bool compact: false
    readonly property bool hasIcon: root.icon.source.toString().length > 0

    icon.width: Theme.px(20)
    icon.height: Theme.px(20)
    icon.color: root.selected ? Theme.accentText : Theme.fontColor

    implicitHeight: Theme.px(42)
    implicitWidth: root.compact ? Theme.px(42) : Theme.px(120)
    leftPadding: Theme.px(11)
    rightPadding: Theme.px(11)

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    background: Rectangle {
        radius: Theme.px(8)
        color: selected
                ? Theme.accent
                : root.hovered
                  ? Qt.tint(Theme.background, Qt.alpha(Theme.fontColor, 0.08))
                  : Theme.elevated
        border.width: Theme.px(2)
        border.color: root.selected ? Theme.accent : Theme.border

        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on border.color { ColorAnimation { duration: 150 } }
    }

    contentItem: Item {
        clip: true
        IconLabel {
            id: iconItem
            visible: root.hasIcon
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: root.icon.width
            height: root.icon.height
            icon: root.icon
            display: AbstractButton.IconOnly
        }
        Label {
            text: root.text
            anchors.left: root.hasIcon ? iconItem.right : parent.left
            anchors.leftMargin: root.hasIcon ? Theme.px(8) : 0
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            font.pixelSize: Theme.px(14)
            font.weight: root.selected ? 600 : 500
            color: root.selected ? Theme.accentText : Theme.fontColor
            horizontalAlignment: width > implicitWidth ? Text.AlignHCenter : Text.AlignLeft
            elide: Text.ElideNone

            Behavior on color { ColorAnimation { duration: 150 } }
        }
    }
}
