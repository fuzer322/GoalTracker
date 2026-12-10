import GoalTracker

AbstractButton {
    id: root

    property bool selected: false

    implicitHeight: Theme.px(42)
    implicitWidth: Theme.px(168)
    leftPadding: Theme.px(12)
    rightPadding: Theme.px(12)

    HoverHandler {
        cursorShape: Qt.PointingHandCursos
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

    contentItem: RowLayout {
        spacing: Theme.px(10)

        Label {
            text: root.text
            font.pixelSize: Theme.px(14)
            font.weight: root.selected ? 600 : 500
            color: root.selected ? Theme.accentText : Theme.fontColor
            Behavior on color { ColorAnimation { duration: 150 } }
        }
    }
}
