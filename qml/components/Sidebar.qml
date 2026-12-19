import GoalTracker

Surface {
    id: root

    property bool collapsed: false
    property bool manualResize: false
    property bool navigationLocked: false
    property real expandedWidth: Theme.px(192)

    readonly property real minExpandedWidth: Theme.px(160)
    property real maxExpandedWidth: Theme.px(280)
    readonly property real collapsedWidth: Theme.px(66)

    property real targetWidth: root.collapsed ? collapsedWidth : Math.max(minExpandedWidth, Math.min(expandedWidth, maxExpandedWidth))
    Behavior on targetWidth {
        enabled: !root.manualResize
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    implicitWidth: root.targetWidth
    Layout.preferredWidth: root.targetWidth
    Layout.minimumWidth: root.targetWidth

    implicitHeight: content.implicitHeight + Theme.px(24)
    radius: Theme.px(8)
    clip: true

    property int currentIndex: 0
    signal pageSelected(int index)
    signal exitRequest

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
                selected: root.currentIndex === 0
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: root.pageSelected(0)
            }

            NavButton {
                icon.source: "qrc:/GoalTracker/svg/calendar.svg"
                text: "Календарь"
                selected: root.currentIndex === 1
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: root.pageSelected(1)
            }

            NavButton {
                icon.source: "qrc:/GoalTracker/svg/goals.svg"
                text: "Цели"
                selected: root.currentIndex === 2
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: root.pageSelected(2)
            }
        }

        Item {
            Layout.fillHeight: true
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.px(6)

            NavButton {
                icon.source: "qrc:/GoalTracker/svg/settings.svg"
                text: "Настройки"
                selected: root.currentIndex === 3
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: root.pageSelected(3)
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
