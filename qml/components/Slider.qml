import QtQuick
import QtQuick.Controls as QQC
import GoalTracker

QQC.Slider {
    id: root

    implicitWidth: Theme.px(200)
    implicitHeight: Theme.px(28)

    HoverHandler {
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    background: Surface {
        anchors.verticalCenter: parent.verticalCenter
        x: root.leftPadding
        width: root.availableWidth
        height: Theme.px(6)
        radius: height / 2
        border.width: Theme.px(1)

        Surface {
            width: root.visualPosition * parent.width
            height: parent.height
            radius: height / 2
            color: Theme.accent
        }
    }

    handle: Surface {
        anchors.verticalCenter: parent.verticalCenter
        x: root.leftPadding + root.visualPosition * (root.availableWidth - width)
        width: Theme.px(18)
        height: Theme.px(18)
        radius: width / 2
        color: root.pressed ? Qt.darker(Theme.accent, 1.1) : Theme.accent
        border.width: Theme.px(2)
        border.color: Theme.surface
        scale: root.hovered || root.pressed ? 1.12 : 1.0

        Behavior on scale {
            NumberAnimation {
                duration: 120
            }
        }
    }
}
