import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Window
import GoalTracker

QQC.ApplicationWindow {
    id: app

    width: SettingsManager.windowWidth
    height: SettingsManager.windowHeight
    visible: true
    title: "Цель. Код будущего"
    color: Theme.background
    minimumWidth: sideBar.minExpandedWidth + Theme.px(800)
    minimumHeight: Math.max(sideBar.implicitHeight + Theme.px(24), Theme.px(600))

    Component.onCompleted: ReminderManager.start()

    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }

    onWidthChanged: {
        sideBar.maxExpandedWidth = Math.max(sideBar.minExpandedWidth, Math.min(Theme.px(280), app.width * 0.35));
        saveWindowTimer.restart();
    }

    onHeightChanged: saveWindowTimer.restart()

    onClosing: function (close) {
        close.accepted = false;
        exitDialog.open();
    }

    Timer {
        id: saveWindowTimer

        interval: 400
        onTriggered: {
            if (app.visibility === Window.Windowed) {
                SettingsManager.saveWindowState(app.width, app.height, sideBar.collapsed);
            } else {
                SettingsManager.setSidebarCollapsed(sideBar.collapsed);
            }
        }
    }

    Timer {
        id: congratsTimer

        property string targetTitle: ""

        interval: 200
        onTriggered: {
            goalCompletedDialog.goalTitle = targetTitle;
            goalCompletedDialog.open();
        }
    }

    GoalModel {
        id: sharedGoalModel
    }

    ConfirmDialog {
        id: exitDialog

        dialogTitle: "Выход"
        message: "Вы действительно хотите выйти из приложения?"
        confirmText: "Выйти"
        onConfirmed: {
            saveWindowTimer.stop();
            if (app.visibility === Window.Windowed) {
                SettingsManager.saveWindowState(app.width, app.height, sideBar.collapsed);
            } else {
                SettingsManager.setSidebarCollapsed(sideBar.collapsed);
            }
            Qt.exit(0);
        }
    }

    GoalCompletedDialog {
        id: goalCompletedDialog
    }

    TaskReminderDialog {
        id: taskReminderDialog

        onOpenTaskRequested: function (goalId, taskId) {
            pageStack.currentIndex = 2;
            goalsPage.openGoalAndTask(goalId, taskId);
        }
    }

    Connections {
        target: DatabaseManager

        function onGoalCompleted(goalId, goalTitle) {
            congratsTimer.targetTitle = goalTitle;
            congratsTimer.restart();
        }

        function onOperationFailed(message) {
            Theme.showToast(message, "warning");
        }
    }

    Connections {
        target: ReminderManager

        function onReminderTriggered(taskId, goalId, taskTitle, goalTitle, deadline) {
            taskReminderDialog.taskId = taskId;
            taskReminderDialog.goalId = goalId;
            taskReminderDialog.taskTitle = taskTitle;
            taskReminderDialog.goalTitle = goalTitle;
            taskReminderDialog.deadline = deadline;
            taskReminderDialog.open();
        }
    }

    Item {
        id: sceneRoot

        anchors.fill: parent
        layer.enabled: Theme.modalCount > 0 || blurEffect.visible

        RowLayout {
            id: main

            anchors.fill: parent
            anchors.margins: Theme.px(12)
            spacing: Theme.px(8)

            Sidebar {
                id: sideBar

                Layout.fillHeight: true
                goalModel: sharedGoalModel
                selectedGoalId: goalsPage.selectedGoalId
                currentIndex: pageStack.currentIndex
                collapsed: SettingsManager.sidebarCollapsed
                navigationLocked: goalsPage.isEditingGoal
                maxExpandedWidth: Math.max(minExpandedWidth, Math.min(Theme.px(280), app.width * 0.35))
                onCollapsedChanged: saveWindowTimer.restart()

                onPageSelected: function (targetIdx) {
                    if (goalsPage.isEditingGoal)
                        return;
                    sideBar.currentIndex = targetIdx;
                    if (targetIdx === 2) {
                        goalsPage.closeEditor();
                    } else if (targetIdx === 3) {
                        settingsStack.currentIndex = 0;
                    }
                    pageStack.currentIndex = targetIdx;
                }

                onGoalSelected: function (goalId) {
                    if (goalsPage.isEditingGoal)
                        return;
                    pageStack.currentIndex = 2;
                    goalsPage.openEditor(goalId);
                }

                onCreateGoalRequested: {
                    if (goalsPage.isEditingGoal)
                        return;
                    pageStack.currentIndex = 2;
                    goalsPage.createNewGoalAndEdit();
                }

                onExitRequest: exitDialog.open()
            }

            Divider {
                sidebar: sideBar
                windowRef: app.contentItem
            }

            StackLayout {
                id: pageStack

                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: SettingsManager.startPage

                Component.onCompleted: {
                    sideBar.currentIndex = SettingsManager.startPage;
                    pageStack.currentIndex = SettingsManager.startPage;
                }

                Connections {
                    target: pageStack

                    function onCurrentIndexChanged() {
                        sideBar.currentIndex = pageStack.currentIndex;
                        if (pageStack.currentIndex !== 2)
                            goalsPage.closeEditor();
                    }
                }

                Dashboard {
                    goalModel: sharedGoalModel
                    opacity: pageStack.currentIndex === 0 ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    }

                    onOpenGoalRequested: function (goalId, taskId) {
                        pageStack.currentIndex = 2;
                        goalsPage.openGoalAtTask(goalId, taskId);
                    }
                }

                Item {
                    id: calendarStack

                    property bool weekMode: false

                    clip: true
                    opacity: pageStack.currentIndex === 1 ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    }

                    Calendar {
                        id: monthCalendarPage

                        anchors.fill: parent
                        goalModel: sharedGoalModel
                        opacity: calendarStack.weekMode ? 0 : 1
                        visible: opacity > 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 200
                                easing.type: Easing.OutCubic
                            }
                        }

                        onSwitchToWeek: {
                            weekCalendarPage.resetToToday();
                            calendarStack.weekMode = true;
                        }

                        onOpenGoalRequested: function (goalId, taskId) {
                            pageStack.currentIndex = 2;
                            goalsPage.openGoalAtTask(goalId, taskId);
                        }
                    }

                    WeekCalendar {
                        id: weekCalendarPage

                        anchors.fill: parent
                        calendarData: monthCalendarPage
                        opacity: calendarStack.weekMode ? 1 : 0
                        visible: opacity > 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 200
                                easing.type: Easing.OutCubic
                            }
                        }

                        onSwitchToMonth: {
                            monthCalendarPage.resetZoom();
                            calendarStack.weekMode = false;
                        }

                        onTaskClicked: function (goalId, taskId) {
                            pageStack.currentIndex = 2;
                            goalsPage.openGoalAtTask(goalId, taskId);
                        }
                    }
                }

                Goals {
                    id: goalsPage

                    goalModel: sharedGoalModel
                    opacity: pageStack.currentIndex === 2 ? 1 : 0
                    onIsEditingGoalChanged: ReminderManager.setEditingGoal(isEditingGoal)

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Item {
                    id: settingsStack

                    property int currentIndex: 0

                    clip: true
                    opacity: pageStack.currentIndex === 3 ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    }

                    Connections {
                        target: pageStack

                        function onCurrentIndexChanged() {
                            if (pageStack.currentIndex !== 3)
                                settingsStack.currentIndex = 0;
                        }
                    }

                    Settings {
                        anchors.fill: parent
                        opacity: settingsStack.currentIndex === 0 ? 1 : 0
                        visible: opacity > 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 200
                                easing.type: Easing.OutCubic
                            }
                        }

                        onOpenThemesRequested: settingsStack.currentIndex = 1
                    }

                    ThemesPage {
                        anchors.fill: parent
                        opacity: settingsStack.currentIndex === 1 ? 1 : 0
                        visible: opacity > 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 200
                                easing.type: Easing.OutCubic
                            }
                        }

                        onBackRequested: settingsStack.currentIndex = 0
                    }
                }
            }
        }
    }

    MultiEffect {
        id: blurEffect

        anchors.fill: sceneRoot
        source: sceneRoot
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 12
        blur: Theme.modalCount > 0 ? 0.35 : 0.0001
        opacity: Math.min(1.0, (blur - 0.0001) / 0.05)
        visible: opacity > 0.0

        Behavior on blur {
            NumberAnimation {
                duration: Theme.modalCount > 0 ? 160 : 130
                easing.type: Theme.modalCount > 0 ? Easing.OutCubic : Easing.InCubic
            }
        }
    }

    ToastNotification {
        id: globalToast

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.px(22)
        z: 100
    }
}
