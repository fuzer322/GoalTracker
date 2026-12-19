import QtQuick
import QtQuick.Controls as QQC
import GoalTracker

QQC.AbstractButton {
    id: root

    implicitWidth: Theme.px(56)
    implicitHeight: Theme.px(28)

    opacity: root.enabled ? 1.0 : 0.45
    Behavior on opacity {
        NumberAnimation {
            duration: 150
        }
    }

    HoverHandler {
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    background: Surface {
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.surface
        border.width: Theme.px(2)
        border.color: Theme.border

        Surface {
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? parent.width - width - Theme.px(4) : Theme.px(4)
            width: Theme.px(28)
            height: Theme.px(20)
            radius: height / 2
            color: Theme.elevated
            border.width: Theme.px(1)

            Behavior on x {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
