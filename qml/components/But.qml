import GoalTracker

AbstractButton {
    id: root

    property bool selected: false
    property bool primary: false
    default property alias content: contentBox.data

    readonly property bool isHighlighted: root.selected || root.primary

    implicitHeight: Theme.px(40)
    implicitWidth: Theme.px(96)
    leftPadding: Theme.px(12)
    rightPadding: Theme.px(12)
    opacity: root.enabled ? 1.0 : 0.45

    HoverHandler {
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    background: Rectangle {
        radius: Theme.px(8)
        color: root.isHighlighted
                ? (root.pressed
                   ? Qt.darker(Theme.accent, 1.1)
                   : Theme.accent)
                : root.pressed
                  ? Qt.tint(Theme.background, Qt.alpha(Theme.fontColor, 0.14))
                  : root.hovered
                    ? Qt.tint(Theme.background, Qt.alpha(Theme.fontColor, 0.08))
                    : Theme.elevated

        border.width: Theme.px(2)
        border.color: root.isHighlighted ? Theme.accent : Theme.border

        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on border.color { ColorAnimation { duration: 150 } }
    }

    contentItem: Item {
        id: contentBox
        clip: true
    }
}
