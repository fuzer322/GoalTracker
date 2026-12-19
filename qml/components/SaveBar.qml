import GoalTracker

Rectangle {
    id: root

    property bool shown: false
    property string message: "Были внесены изменения, подтвердить их?"
    property string cancelText: "Отмена"
    property string saveText: "Сохранить"

    signal canceled
    signal saved

    height: Theme.px(56)
    radius: Theme.px(12)
    color: Theme.elevated
    border.width: Theme.px(1)
    border.color: Theme.border

    opacity: root.shown ? 1.0 : 0
    visible: opacity > 0.1
    transform: Translate {
        y: root.shown ? 0 : Theme.px(24)
        Behavior on y {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutBack
                easing.overshoot: 1.1
            }
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 180
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.px(16)
        anchors.rightMargin: Theme.px(10)
        spacing: Theme.px(10)

        Label {
            text: root.message
            font.pixelSize: Theme.px(14)
            font.weight: 500
            color: Theme.fontColor
            Layout.fillWidth: true
            elide: Text.ElideRight
            Behavior on color {
                ColorAnimation {
                    duration: 150
                }
            }
        }

        But {
            implicitHeight: Theme.px(36)
            text: root.cancelText
            onClicked: root.canceled()
        }

        But {
            implicitHeight: Theme.px(36)
            primary: true
            text: root.saveText
            onClicked: root.saved()
        }
    }
}
