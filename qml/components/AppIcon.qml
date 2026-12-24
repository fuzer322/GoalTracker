import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import GoalTracker

Item {
    id: root

    property string source: ""
    property real size: Theme.px(16)
    property color color: Theme.fontColor

    implicitWidth: size
    implicitHeight: size

    IconLabel {
        anchors.centerIn: parent
        width: root.size
        height: root.size
        icon.source: root.source
        icon.width: root.size
        icon.height: root.size
        icon.color: root.color
        display: AbstractButton.IconOnly

        Behavior on icon.color {
            ColorAnimation {
                duration: 150
            }
        }
    }
}
