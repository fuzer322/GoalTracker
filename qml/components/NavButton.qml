import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import GoalTracker

But {
    id: root

    property bool compact: false

    readonly property bool hasIcon: root.icon.source.toString().length > 0

    icon.width: Theme.px(20)
    icon.height: Theme.px(20)
    icon.color: root.isHighlighted ? Theme.accentText : Theme.fontColor
    implicitHeight: Theme.px(42)
    implicitWidth: root.compact ? Theme.px(42) : Theme.px(120)
    leftPadding: Theme.px(11)
    rightPadding: Theme.px(11)

    Behavior on icon.color {
        ColorAnimation {
            duration: 150
        }
    }

    IconLabel {
        id: iconItem

        visible: root.hasIcon
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: root.icon.width
        height: root.icon.height
        icon: root.icon
        display: AbstractButton.IconOnly
    }

    Label {
        text: root.text
        anchors.left: root.hasIcon ? iconItem.right : parent.left
        anchors.leftMargin: root.hasIcon ? Theme.px(8) : 0
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        font.pixelSize: Theme.px(14)
        font.weight: root.isHighlighted ? 600 : 500
        color: root.isHighlighted ? Theme.accentText : Theme.fontColor
        horizontalAlignment: parent.width > implicitWidth ? Text.AlignHCenter : Text.AlignLeft
        elide: Text.ElideNone
    }
}
