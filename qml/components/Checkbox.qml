import QtQuick
import QtQuick.Controls as QQC
import GoalTracker

QQC.AbstractButton {
    id: root

    implicitWidth: contentRow.implicitWidth
    implicitHeight: Math.max(Theme.px(24), contentRow.implicitHeight)
    opacity: root.enabled ? 1.0 : 0.45

    HoverHandler {
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    contentItem: RowLayout {
        id: contentRow
        spacing: Theme.px(8)

        Surface {
            implicitWidth: Theme.px(20)
            implicitHeight: Theme.px(20)
            radius: Theme.px(5)
            color: root.checked ? Theme.accent : Theme.elevated
            border.width: Theme.px(2)
            border.color: root.checked ? Theme.accent : (root.hovered ? Theme.textSecondary : Theme.border)

            Label {
                anchors.centerIn: parent
                visible: root.checked
                text: "✓"
                font.pixelSize: Theme.px(12)
                font.weight: Font.Bold
                color: Theme.accentText
            }
        }

        Label {
            visible: root.text !== ""
            text: root.text
            font.pixelSize: Theme.px(13)
            font.weight: 500
            color: Theme.fontColor
        }
    }
}
