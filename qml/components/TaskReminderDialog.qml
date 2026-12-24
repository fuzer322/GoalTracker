import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import GoalTracker

Dialog {
    id: root

    property int taskId: -1
    property int goalId: -1
    property string taskTitle: ""
    property string goalTitle: ""
    property string deadline: ""
    property bool modalCounted: false

    signal openTaskRequested(int goalId, int taskId)

    anchors.centerIn: Overlay.overlay
    width: Theme.px(420)
    padding: Theme.px(22)
    modal: true
    focus: true
    closePolicy: Popup.NoAutoClose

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
            from: 0.92
            to: 1.0
            duration: 200
            easing.type: Easing.OutBack
            easing.overshoot: 1.15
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
            to: 0.95
            duration: 130
            easing.type: Easing.InCubic
        }
    }

    background: Surface {
        radius: Theme.px(14)
        color: Theme.surface
        border.width: Theme.px(2)
        border.color: Theme.deadline
    }

    contentItem: ColumnLayout {
        spacing: Theme.px(14)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(12)

            Surface {
                implicitWidth: Theme.px(42)
                implicitHeight: Theme.px(42)
                radius: Theme.px(10)
                color: Qt.alpha(Theme.deadline, 0.16)
                border.width: Theme.px(1.5)
                border.color: Theme.deadline

                AppIcon {
                    anchors.centerIn: parent
                    source: "qrc:/GoalTracker/svg/clock.svg"
                    size: Theme.px(20)
                    color: Theme.deadlineText
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(2)

                Label {
                    text: "Напоминание о сроке задачи"
                    font.pixelSize: Theme.px(16)
                    font.weight: Font.Bold
                    Layout.fillWidth: true
                }

                Label {
                    text: "Срок: " + Theme.formatDate(root.deadline)
                    font.pixelSize: Theme.px(12)
                    font.weight: Font.DemiBold
                    color: Theme.deadlineText
                    Layout.fillWidth: true
                }
            }
        }

        Surface {
            Layout.fillWidth: true
            implicitHeight: infoCol.implicitHeight + Theme.px(20)
            radius: Theme.px(10)
            color: Theme.elevated
            border.width: Theme.px(1)
            border.color: Theme.border

            ColumnLayout {
                id: infoCol

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Theme.px(10)
                spacing: Theme.px(4)

                Label {
                    text: root.taskTitle
                    font.pixelSize: Theme.px(14)
                    font.weight: Font.Bold
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Label {
                    text: "Цель: " + root.goalTitle
                    font.pixelSize: Theme.px(12)
                    color: Theme.textSecondary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: Theme.px(8)
            rowSpacing: Theme.px(8)

            But {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                primary: true
                onClicked: {
                    let tId = root.taskId;
                    if (!ReminderManager.canCompleteTask(tId)) {
                        root.close();
                        Theme.showToast("Нельзя выполнить этот этап раньше предыдущего.", "warning");
                        return;
                    }
                    root.close();
                    DatabaseManager.setTaskCompleted(tId, true);
                    Theme.showToast("Задача отмечена выполненной.", "success");
                }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: Theme.px(6)

                    AppIcon {
                        source: "qrc:/GoalTracker/svg/check.svg"
                        size: Theme.px(15)
                        color: Theme.accentText
                    }

                    Label {
                        text: "Выполнить"
                        font.pixelSize: Theme.px(14)
                        font.weight: 600
                        color: Theme.accentText
                    }
                }
            }

            But {
                id: postponeBtn

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                onClicked: postponeMenu.open()

                RowLayout {
                    anchors.centerIn: parent
                    spacing: Theme.px(6)

                    Label {
                        text: "Перенести"
                        font.pixelSize: Theme.px(14)
                        font.weight: 500
                        color: Theme.fontColor
                    }

                    AppIcon {
                        source: "qrc:/GoalTracker/svg/chevron-down.svg"
                        size: Theme.px(14)
                        color: Theme.textSecondary
                        rotation: postponeMenu.visible ? 180 : 0

                        Behavior on rotation {
                            NumberAnimation {
                                duration: 160
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }

                ActionMenu {
                    id: postponeMenu

                    x: 0
                    width: parent.width
                    anchorHeight: postponeBtn.height
                    items: [
                        {
                            label: "+ 1 час",
                            minutes: 60
                        },
                        {
                            label: "+ 3 часа",
                            minutes: 180
                        },
                        {
                            label: "+ 1 день",
                            minutes: 1440
                        },
                        {
                            label: "+ 3 дня",
                            minutes: 4320
                        }
                    ]
                    onTriggered: function (itemData) {
                        let tId = root.taskId;
                        let newStr = ReminderManager.postponeTask(tId, itemData.minutes);
                        if (newStr !== "") {
                            root.close();
                            Theme.showToast("Срок перенесён на " + Theme.formatDate(newStr), "info");
                        } else {
                            Theme.showToast("Нельзя сдвинуть так далеко: мешает следующий этап или дедлайн цели.", "warning");
                        }
                    }
                }
            }

            But {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: "Открыть задачу"
                onClicked: {
                    let gId = root.goalId;
                    let tId = root.taskId;
                    root.close();
                    root.openTaskRequested(gId, tId);
                }
            }

            But {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: "Закрыть"
                onClicked: root.close()
            }
        }
    }
}
