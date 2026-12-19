import GoalTracker

Dialog {
    id: root

    anchors.centerIn: Overlay.overlay
    width: Theme.px(340)
    padding: Theme.px(20)
    modal: true
    Overlay.modal: Rectangle {
        color: Qt.alpha("#000000", 0.45)
    }

    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    background: Surface {
        radius: Theme.px(12)
        border.width: Theme.px(2)
    }

    contentItem: ColumnLayout {
        spacing: Theme.px(12)

        Label {
            text: "Выход"
            font.pixelSize: Theme.px(16)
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
                text: "Отмена"
            }

            But {
                Layout.fillWidth: true
                primary: true
                onClicked: Qt.exit(0)
                text: "Выйти"
            }
        }
    }
}
