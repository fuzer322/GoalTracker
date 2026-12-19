import QtQuick
import QtQuick.Controls as QQC
import GoalTracker

QQC.Label {
    color: Theme.fontColor
    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }
}
