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
        sidebar.maxExpandedWidth = Math.max(sidebar.minExpandedWidth, Math.min(Theme.px(280), app.width * 0.35))
    }

    minimumWidth: sidebar.collapsedWidth + Theme.px(440)
    minimumHeight: sidebar.implicitHeight + Theme.px(24)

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
            id: sidebar
            Layout.fillHeight: true

            maxExpandedWidth: Math.max(minExpandedWidth, Math.min(Theme.px(280), app.width * 0.35))

            onPageSelected: function(page) { pageStack.currentIndex = app.pageOrder.indexOf(page) }
            onExitRequest: exitDialog.open()
        }

        Divider {
            sidebar: sidebar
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
            Settings {}
        }
    }
}
