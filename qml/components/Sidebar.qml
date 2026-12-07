import QtQuick
import QtQuick.Layouts
import GoalTracker

Rectangle {
    id: sidebar

    color: Theme.surface
    implicitWidth: content.implicitWidth

    property string currentPage: "dashboard"
    signal pageSelected(string page)

    ColumnLayout {
        id: content

        width: implicitWidth
        anchors.fill: parent
        spacing: Theme.px(2)
        ColumnLayout {
            NavButton {
                text: "Дашборд"
                selected: sidebar.currentPage == "dashboard"

                onClicked: {
                    sidebar.currentPage = "dashboard"
                    sidebar.pageSelected("dashboard")
                }
            }

            NavButton {
                text: "Календарь"
                selected: sidebar.currentPage == "calendar"

                onClicked: {
                    sidebar.currentPage = "calendar"
                    sidebar.pageSelected("calendar")
                }
            }

            NavButton {
                text: "Цели"
                selected: sidebar.currentPage == "goals"

                onClicked: {
                    sidebar.currentPage = "goals"
                    sidebar.pageSelected("goals")
                }
            }
        }
        Item {
            Layout.fillHeight: true
        }
        ColumnLayout {
            NavButton {
                icon: "⚙"
                text: "Настройки"
                selected: sidebar.currentPage === "settings"

                onClicked: {
                    sidebar.currentPage = "settings"
                    sidebar.pageSelected("settings")
                }
            }

            NavButton {
                icon: "⇥"
                text: "Выход"
            }
        }
    }
}
