import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import GoalTracker

Dialog {
    id: root

    property string goalTitle: ""
    property bool modalCounted: false

    anchors.centerIn: Overlay.overlay
    width: Theme.px(400)
    padding: Theme.px(24)
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    onAboutToShow: {
        if (!modalCounted) {
            modalCounted = true;
            Theme.modalCount++;
            ReminderManager.setDialogActive(true);
        }
    }

    onAboutToHide: {
        if (modalCounted) {
            modalCounted = false;
            Theme.modalCount = Math.max(0, Theme.modalCount - 1);
            ReminderManager.setDialogActive(false);
        }
    }

    Overlay.modal: Rectangle {
        color: Qt.alpha("#000000", 0.3)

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
            duration: 180
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            property: "scale"
            from: 0.88
            to: 1.0
            duration: 240
            easing.type: Easing.OutBack
            easing.overshoot: 1.25
        }
    }

    exit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1.0
            to: 0.0
            duration: 140
            easing.type: Easing.InCubic
        }

        NumberAnimation {
            property: "scale"
            from: 1.0
            to: 0.95
            duration: 140
            easing.type: Easing.InCubic
        }
    }

    background: Item {
        Rectangle {
            id: outerGlow

            anchors.fill: cardSurface
            anchors.margins: -Theme.px(10)
            radius: Theme.px(20)
            color: Qt.alpha(Theme.completed, 0.16)

            SequentialAnimation on scale {
                running: root.visible
                loops: Animation.Infinite

                NumberAnimation {
                    from: 0.98
                    to: 1.03
                    duration: 1100
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    from: 1.03
                    to: 0.98
                    duration: 1100
                    easing.type: Easing.InOutSine
                }
            }
        }

        Surface {
            id: cardSurface

            anchors.fill: parent
            radius: Theme.px(14)
            color: Theme.surface
            border.width: Theme.px(2)
            border.color: Theme.completed
        }
    }

    contentItem: ColumnLayout {
        spacing: Theme.px(14)

        Surface {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Theme.px(52)
            implicitHeight: Theme.px(52)
            radius: width / 2
            color: Qt.alpha(Theme.completed, 0.16)
            border.width: Theme.px(2)
            border.color: Theme.completed

            AppIcon {
                anchors.centerIn: parent
                source: "qrc:/GoalTracker/svg/award.svg"
                size: Theme.px(26)
                color: Theme.completedText
            }
        }

        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "Цель достигнута. Отличная работа!"
            font.pixelSize: Theme.px(17)
            font.weight: Font.Bold
            wrapMode: Text.WordWrap
        }

        Label {
            visible: root.goalTitle !== ""
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "«" + root.goalTitle + "»"
            font.pixelSize: Theme.px(13)
            font.weight: 500
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
        }

        But {
            Layout.fillWidth: true
            Layout.topMargin: Theme.px(4)
            primary: true
            text: "Отлично!"
            onClicked: root.close()
        }
    }
}
