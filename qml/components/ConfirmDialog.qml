import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import GoalTracker

Dialog {
    id: root

    property string dialogTitle: "Подтверждение"
    property string message: ""
    property string cancelText: "Отмена"
    property string confirmText: "Подтвердить"
    property bool modalCounted: false

    signal confirmed

    anchors.centerIn: Overlay.overlay
    width: Theme.px(360)
    padding: Theme.px(20)
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    onAboutToShow: {
        if (!modalCounted) {
            modalCounted = true;
            Theme.modalCount++;
        }
    }

    onAboutToHide: {
        if (modalCounted) {
            modalCounted = false;
            Theme.modalCount = Math.max(0, Theme.modalCount - 1);
        }
    }

    Overlay.modal: Rectangle {
        color: Qt.alpha("#000000", 0.52)

        Behavior on color {
            ColorAnimation {
                duration: 180
            }
        }
    }

    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0.0
            to: 1.0
            duration: 160
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            property: "scale"
            from: 0.94
            to: 1.0
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    exit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1.0
            to: 0.0
            duration: 130
            easing.type: Easing.InCubic
        }

        NumberAnimation {
            property: "scale"
            from: 1.0
            to: 0.96
            duration: 130
            easing.type: Easing.InCubic
        }
    }

    background: Surface {
        radius: Theme.px(12)
        border.width: Theme.px(2)
    }

    contentItem: ColumnLayout {
        spacing: Theme.px(12)

        Label {
            text: root.dialogTitle
            font.pixelSize: Theme.px(16)
            font.weight: 600
        }

        Label {
            text: root.message
            font.pixelSize: Theme.px(13)
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        RowLayout {
            Layout.topMargin: Theme.px(4)
            spacing: Theme.px(10)

            But {
                Layout.fillWidth: true
                text: root.cancelText
                onClicked: root.close()
            }

            But {
                Layout.fillWidth: true
                primary: true
                text: root.confirmText
                onClicked: {
                    root.close();
                    root.confirmed();
                }
            }
        }
    }
}
