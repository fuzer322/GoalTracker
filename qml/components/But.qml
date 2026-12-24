import QtQuick
import QtQuick.Controls
import GoalTracker

AbstractButton {
    id: root

    property bool selected: false
    property bool primary: false

    default property alias content: contentBox.data
    readonly property bool isHighlighted: root.selected || root.primary

    implicitHeight: Theme.px(40)
    implicitWidth: Math.max(Theme.px(96), defaultLabel.visible ? (defaultLabel.implicitWidth + leftPadding + rightPadding) : Theme.px(96))
    leftPadding: Theme.px(12)
    rightPadding: Theme.px(12)
    scale: root.pressed ? 0.97 : 1.0
    opacity: root.enabled ? 1.0 : 0.45

    Behavior on scale {
        NumberAnimation {
            duration: 110
            easing.type: Easing.OutCubic
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 150
        }
    }

    HoverHandler {
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    background: Surface {
        color: root.isHighlighted ? (root.pressed ? Qt.darker(Theme.accent, 1.1) : Theme.accent) : root.pressed ? Qt.tint(Theme.background, Qt.alpha(Theme.fontColor, 0.14)) : root.hovered ? Qt.tint(Theme.background, Qt.alpha(Theme.fontColor, 0.08)) : Theme.elevated
        border.width: Theme.px(2)
        border.color: root.isHighlighted ? Theme.accent : Theme.border
    }

    contentItem: Item {
        id: contentBox

        clip: true

        Label {
            id: defaultLabel

            visible: root.text !== "" && contentBox.children.length === 1
            anchors.centerIn: parent
            text: root.text
            font.pixelSize: Theme.px(14)
            font.weight: root.isHighlighted ? 600 : 500
            color: root.isHighlighted ? Theme.accentText : Theme.fontColor
        }
    }
}
