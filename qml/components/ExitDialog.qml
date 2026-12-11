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
        border.width: Theme.px(2)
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
            Layout.topMargin: Theme.px(4)
            spacing: Theme.px(10)

            But {
                Layout.fillWidth: true
                onClicked: root.close()

                Label {
                    anchors.centerIn: parent
                    text: "Отмена"
                    font.pixelSize: Theme.px(14)
                    font.weight: 500
                    color: Theme.fontColor
                }
            }

            But {
                Layout.fillWidth: true
                primary: true
                onClicked: Qt.exit(0)

                Label {
                    anchors.centerIn: parent
                    text: "Выйти"
                    font.pixelSize: Theme.px(14)
                    font.weight: 600
                    color: Theme.accentText
                }
            }
        }
    }
}
