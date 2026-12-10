import GoalTracker

Dialog {
    id: root

    anchors.centerIn: Overlay.overlay
    width: Theme.px(340)
    padding: Theme.px(20)
    modal: true
    Overlay.modal: Rectangle { color: Qt.alpha("#000000", 0.45) }

    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    background: Rectangle {
        color: Theme.surface
        radius: Theme.px(12)
        border.width: Theme.px(1)
        border.color: Theme.border
    }

    contentItem: ColumnLayout {
        spacing: Theme.px(12)

        Label {
            text: "Выход"
            font.pixelSize: Theme.px(16)
            color: Theme.fontColor
            font.weight: 600
        }
        Label {
            text: "Вы выходите"
            font.pixelSize: Theme.px(14)
            color: Theme.textSecondary
        }
        RowLayout {
            spacing: Theme.px(10)
            NavButton {
                implicitWidth: 0
                text: "Отмена"
                Layout.fillWidth: true
                onClicked: root.close()
            }
            NavButton {
                implicitWidth: 0
                text: "Выйти"
                Layout.fillWidth: true
                selected: true
                onClicked: Qt.exit(0)
            }
        }
    }
}
