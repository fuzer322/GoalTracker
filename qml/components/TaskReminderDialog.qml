import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import GoalTracker

Dialog {
    id: root

    property int taskId: -1
    property int goalId: -1
    property string taskTitle: ""
    property string goalTitle: ""
    property string deadline: ""

    signal openTaskRequested(int goalId, int taskId)

    anchors.centerIn: Overlay.overlay
    width: Theme.px(420)
    padding: Theme.px(22)

    modal: true
    Overlay.modal: Rectangle {
        color: Qt.alpha("#000000", 0.52)
        Behavior on color {
            ColorAnimation {
                duration: 180
            }
        }
    }

    focus: true
    closePolicy: Popup.NoAutoClose

    onAboutToShow: {
        Theme.modalCount++;
        ReminderManager.setDialogActive(true);
    }
    onClosed: {
        Theme.modalCount = Math.max(0, Theme.modalCount - 1);
        ReminderManager.setDialogActive(false);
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
                    text: "Срок: " + Theme.formatRuDateTime(root.deadline)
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
            }

            But {
                id: postponeBtn
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: "Перенести ▾"
                onClicked: postponeMenu.open()

                QQC.Popup {
                    id: postponeMenu
                    x: 0
                    y: parent.height + Theme.px(4)
                    width: parent.width
                    padding: Theme.px(4)

                    background: Surface {
                        radius: Theme.px(10)
                        color: Theme.elevated
                        border.width: Theme.px(1)
                        border.color: Theme.border
                    }

                    enter: Transition {
                        NumberAnimation {
                            property: "opacity"
                            from: 0.0
                            to: 1.0
                            duration: 140
                            easing.type: Easing.OutCubic
                        }
                        NumberAnimation {
                            property: "y"
                            from: postponeBtn.height - Theme.px(4)
                            to: postponeBtn.height + Theme.px(4)
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }

                    exit: Transition {
                        NumberAnimation {
                            property: "opacity"
                            from: 1.0
                            to: 0.0
                            duration: 110
                            easing.type: Easing.InCubic
                        }
                    }

                    contentItem: ColumnLayout {
                        spacing: Theme.px(2)

                        Repeater {
                            model: [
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

                            delegate: QQC.AbstractButton {
                                id: optBtn
                                Layout.fillWidth: true
                                implicitHeight: Theme.px(32)

                                HoverHandler {
                                    cursorShape: Qt.PointingHandCursor
                                }

                                background: Surface {
                                    radius: Theme.px(6)
                                    color: optBtn.hovered ? Theme.accentSoft : "transparent"
                                }

                                contentItem: Label {
                                    leftPadding: Theme.px(10)
                                    rightPadding: Theme.px(10)
                                    text: modelData.label
                                    font.pixelSize: Theme.px(13)
                                    font.weight: 500
                                    verticalAlignment: Text.AlignVCenter
                                }

                                onClicked: {
                                    postponeMenu.close();
                                    let tId = root.taskId;
                                    let newStr = ReminderManager.postponeTask(tId, modelData.minutes);
                                    if (newStr !== "") {
                                        root.close();
                                        Theme.showToast("Срок перенесён на " + Theme.formatRuDateTime(newStr), "info");
                                    } else {
                                        Theme.showToast("Нельзя сдвинуть так далеко: мешает следующий этап или дедлайн цели.", "warning");
                                    }
                                }
                            }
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
