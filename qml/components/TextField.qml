import QtQuick
import QtQuick.Controls as QQC
import GoalTracker

QQC.TextField {
    id: root

    implicitWidth: Theme.px(200)
    implicitHeight: Theme.px(42)
    leftPadding: Theme.px(12)
    rightPadding: Theme.px(12)

    font.pixelSize: Theme.px(13)
    color: Theme.fontColor
    placeholderTextColor: Theme.textSecondary
    selectionColor: Theme.accent
    selectedTextColor: Theme.accentText

    background: Surface {
        radius: Theme.px(8)
        color: Theme.elevated
        border.width: Theme.px(2)
        border.color: root.activeFocus ? Theme.accent : (root.hovered ? Theme.textSecondary : Theme.border)
    }
}
