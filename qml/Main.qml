import GoalTracker

ApplicationWindow {
    id: app
    width: Theme.px(850)
    height: Theme.px(550)
    visible: true
    title: "GoalTracker"
    color: Theme.background
    Behavior on color { ColorAnimation { duration: 150 } }

    minimumWidth: sidebar.implicitWidth + Theme.px(440)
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
        spacing: Theme.px(12)

        Sidebar {
            id: sidebar
            Layout.fillHeight: true

            onPageSelected: function(page) { pageStack.currentIndex = app.pageOrder.indexOf(page) }
            onExitRequest: exitDialog.open()
        }

        Rectangle {
            Layout.preferredWidth: Theme.px(1)
            Layout.fillHeight: true
            color: Theme.border
            Behavior on color { ColorAnimation { duration: 150 } }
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
