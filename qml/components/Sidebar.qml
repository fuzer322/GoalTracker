import QtQuick
import QtQuick.Layouts
import GoalTracker

Rectangle {
    id: sidebar
    color: Theme.surface

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        ColumnLayout {
            NavButton {
                text: "Дашборд"
            }
            NavButton {
                text: "Календарь"
            }
            NavButton {
                text: "Цели"
            }
        }
        Item {
            Layout.fillHeight: true
        }
        ColumnLayout {
            NavButton {
                text: "Настройки"
                icon: "⚙"
                selected: true
            }
            NavButton {
                text: "Выход"
                icon: "⇥"
            }
        }
    }
}
