import GoalTracker

Rectangle {
    id: root
    color: Theme.surface
    Behavior on color { ColorAnimation { duration: 150 } }

    implicitWidth: content.implicitWidth + Theme.px(24)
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
            NavButton {
                text: "Дашборд"
                selected: root.currentPage == "dashboard"

                onClicked: {
                    root.currentPage = "dashboard"
                    root.pageSelected("dashboard")
                }
            }

            NavButton {
                text: "Календарь"
                selected: root.currentPage == "calendar"

                onClicked: {
                    root.currentPage = "calendar"
                    root.pageSelected("calendar")
                }
            }

            NavButton {
                text: "Цели"
                selected: root.currentPage == "goals"

                onClicked: {
                    root.currentPage = "goals"
                    root.pageSelected("goals")
                }
            }
        }
        Item {
            Layout.fillHeight: true
        }
        ColumnLayout {
            NavButton {
                text: "Настройки"
                selected: root.currentPage === "settings"

                onClicked: {
                    root.currentPage = "settings"
                    root.pageSelected("settings")
                }
            }

            NavButton {
                text: "Выход"
                onClicked: root.exitRequest()
            }
        }
    }
}
