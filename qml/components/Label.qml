import QtQuick
import QtQuick.Controls as QQC
import GoalTracker

QQC.Label {
    id: root

    color: Theme.fontColor

    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }
}
