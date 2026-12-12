import GoalTracker

ApplicationWindow {
    id: app
    width: Theme.px(850)
    height: Theme.px(550)
    visible: true
    title: "GoalTracker"
    color: Theme.background
    Behavior on color { ColorAnimation { duration: 150 } }

    onWidthChanged: {
        sideBar.maxExpandedWidth = Math.max(sideBar.minExpandedWidth, Math.min(Theme.px(280), app.width * 0.35))
    }

    minimumWidth: sideBar.width + Theme.px(460)
    minimumHeight: sideBar.implicitHeight + Theme.px(24)

    readonly property var pageOrder: ["dashboard", "calendar", "goals", "settings"]

    ExitDialog {
        id: exitDialog
    }

    onClosing: function(close) {
        close.accepted = false
        exitDialog.open()
    }

    RowLayout {
        id: main
        anchors.fill: parent
        anchors.margins: Theme.px(12)
        spacing: Theme.px(8)

        Sidebar {
            id: sideBar
            Layout.fillHeight: true

            maxExpandedWidth: Math.max(minExpandedWidth, Math.min(Theme.px(280), app.width * 0.35))

            onPageSelected: function(page) { pageStack.currentIndex = app.pageOrder.indexOf(page) }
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
            currentIndex: 0

            Dashboard {}
            Calendar {}
            Goals {}

            Item {
                id: settingsStack
                property int currentIndex: 0
                property bool animateSwipe: false
                clip: true

                Connections {
                    target: pageStack
                    function onCurrentIndexChanged() {
                        if (pageStack.currentIndex === 3) {
                            settingsStack.animateSwipe = false
                            settingsStack.currentIndex = 0
                        }
                    }
                }

                Settings {
                    width: parent.width
                    height: parent.height
                    x: settingsStack.currentIndex === 0 ? 0 : -width * 0.25
                    opacity: settingsStack.currentIndex === 0 ? 1.0 : 0.4
                    onOpenThemesRequested: {
                        settingsStack.animateSwipe = true
                        settingsStack.currentIndex = 1
                    }

                    Behavior on x {
                        enabled: settingsStack.animateSwipe
                        NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                    }
                    Behavior on opacity {
                        enabled: settingsStack.animateSwipe
                        NumberAnimation { duration: 240 }
                    }
                }

                ThemesPage {
                    width: parent.width
                    height: parent.height
                    x: settingsStack.currentIndex === 1 ? 0 : width
                    visible: x < width
                    onBackRequested: {
                        settingsStack.animateSwipe = true
                        settingsStack.currentIndex = 0
                    }

                    Behavior on x {
                        enabled: settingsStack.animateSwipe
                        NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                    }
                }
            }
        }
    }
}
