import GoalTracker

ApplicationWindow {
    id: app
    width: Theme.px(850)
    height: Theme.px(550)
    visible: true
    title: "GoalTracker"
    color: Theme.background
    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }

    onWidthChanged: {
        sideBar.maxExpandedWidth = Math.max(sideBar.minExpandedWidth, Math.min(Theme.px(280), app.width * 0.35));
    }

    minimumWidth: sideBar.width + Theme.px(700)
    minimumHeight: sideBar.implicitHeight + Theme.px(24)

    GoalModel {
        id: sharedGoalModel
    }

    ExitDialog {
        id: exitDialog
    }

    onClosing: function (close) {
        close.accepted = false;
        exitDialog.open();
    }

    RowLayout {
        id: main
        anchors.fill: parent
        anchors.margins: Theme.px(12)
        spacing: Theme.px(8)

        Sidebar {
            id: sideBar
            Layout.fillHeight: true
            currentIndex: pageStack.currentIndex

            maxExpandedWidth: Math.max(minExpandedWidth, Math.min(Theme.px(280), app.width * 0.35))

            onPageSelected: function (targetIdx) {
                sideBar.currentIndex = targetIdx;
                if (targetIdx === 2) {
                    goalsPage.closeEditor();
                } else if (targetIdx === 3) {
                    settingsStack.currentIndex = 0;
                }
                pageStack.currentIndex = targetIdx;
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
                    if (pageStack.currentIndex !== 2) {
                        goalsPage.closeEditor();
                    }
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
                onOpenGoalRequested: function (goalId) {
                    pageStack.currentIndex = 2;
                    goalsPage.openEditor(goalId);
                }
            }

            Calendar {
                opacity: pageStack.currentIndex === 1 ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Goals {
                id: goalsPage
                goalModel: sharedGoalModel
                opacity: pageStack.currentIndex === 2 ? 1 : 0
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
                        if (pageStack.currentIndex !== 3) {
                            settingsStack.currentIndex = 0;
                        }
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
                    onOpenThemesRequested: {
                        settingsStack.currentIndex = 1;
                    }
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
                    onBackRequested: {
                        settingsStack.currentIndex = 0;
                    }
                }
            }
        }
    }
}
