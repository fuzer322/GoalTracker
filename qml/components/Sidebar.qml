import GoalTracker

Rectangle {
    id: root
    color: Theme.surface
    Behavior on color { ColorAnimation { duration: 150 } }

    property bool collapsed: false
    property bool manualResize: false
    property real expandedWidth: Theme.px(192)

    readonly property real minExpandedWidth: Theme.px(160)
    property real maxExpandedWidth: Theme.px(280)
    readonly property real collapsedWidth: Theme.px(66)

    property real targetWidth: root.collapsed
                               ? collapsedWidth
                               : Math.max(minExpandedWidth, Math.min(expandedWidth, maxExpandedWidth))
    Behavior on targetWidth {
        enabled: !root.manualResize
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    implicitWidth: root.targetWidth
    Layout.preferredWidth: root.targetWidth
    Layout.minimumWidth: root.targetWidth

    implicitHeight: content.implicitHeight + Theme.px(24)
    radius: Theme.px(8)
    clip: true

    property string currentPage: "dashboard"
    signal pageSelected(string page)
    signal exitRequest()

    ColumnLayout {
        id: content

        anchors.fill: parent
        anchors.margins: Theme.px(12)
        spacing: Theme.px(2)

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.px(6)
            NavButton {
                icon.source: "qrc:/GoalTracker/svg/dashboard.svg"
                text: "Дашборд"
                selected: root.currentPage === "dashboard"
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: { root.currentPage = "dashboard"; root.pageSelected("dashboard") }
            }
            NavButton {
                icon.source: "qrc:/GoalTracker/svg/calendar.svg"
                text: "Календарь"
                selected: root.currentPage === "calendar"
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: { root.currentPage = "calendar"; root.pageSelected("calendar") }
            }
            NavButton {
                icon.source: "qrc:/GoalTracker/svg/goals.svg"
                text: "Цели"
                selected: root.currentPage === "goals"
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: { root.currentPage = "goals"; root.pageSelected("goals") }
            }
        }

        Item { Layout.fillHeight: true }

        ColumnLayout {
            Layout.fillWidth: true
            NavButton {
                icon.source: "qrc:/GoalTracker/svg/settings.svg"
                text: "Настройки"
                selected: root.currentPage === "settings"
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: { root.currentPage = "settings"; root.pageSelected("settings") }
            }
            NavButton {
                icon.source: "qrc:/GoalTracker/svg/exit.svg"
                text: "Выход"
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: root.exitRequest()
            }
        }
    }
}
