import QtQuick
import GoalTracker

Rectangle {
    id: root

    radius: Theme.px(8)
    color: Theme.surface
    border.width: 0
    border.color: Theme.border

    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }

    Behavior on border.color {
        ColorAnimation {
            duration: 150
        }
    }
}
