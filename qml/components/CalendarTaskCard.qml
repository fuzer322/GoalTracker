import QtQuick
import QtQuick.Layouts
import GoalTracker

Surface {
    id: root

    property var taskEvent: ({})
    property bool compact: false

    signal clicked

    radius: Theme.px(8)
    color: Theme.elevated
    border.width: Theme.px(1)
    border.color: cardArea.containsMouse ? Theme.accent : (taskEvent.isCurrent ? Qt.alpha(Theme.accent, 0.55) : Theme.border)
    implicitHeight: cardRow.implicitHeight + Theme.px(14)
    scale: cardArea.pressed ? 0.985 : 1.0

    Behavior on scale {
        NumberAnimation {
            duration: 100
            easing.type: Easing.OutCubic
        }
    }

    MouseArea {
        id: cardArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    RowLayout {
        id: cardRow

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Theme.px(8)
        spacing: Theme.px(9)

        Rectangle {
            Layout.preferredWidth: Theme.px(10)
            Layout.preferredHeight: Theme.px(10)
            radius: width / 2
            color: root.taskEvent.isDone ? Theme.completed : (root.taskEvent.isCurrent ? Theme.accent : Theme.surface)
            border.width: Theme.px(2)
            border.color: root.taskEvent.isDone ? Theme.completed : (root.taskEvent.isCurrent ? Theme.accent : Theme.textSecondary)
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.px(2)

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.px(8)

                Label {
                    text: root.taskEvent.title || ""
                    font.pixelSize: Theme.px(13)
                    font.weight: root.taskEvent.isCurrent ? Font.Bold : 600
                    font.strikeout: Boolean(root.taskEvent.isDone)
                    color: root.taskEvent.isDone ? Theme.textSecondary : Theme.fontColor
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Label {
                    text: (root.taskEvent.timeStr || "") + (root.taskEvent.goalTitle ? (" • " + root.taskEvent.goalTitle) : "")
                    font.pixelSize: Theme.px(11)
                    font.weight: root.taskEvent.isCurrent ? Font.DemiBold : Font.Normal
                    color: root.taskEvent.isCurrent ? Theme.accent : Theme.textSecondary
                    elide: Text.ElideRight
                    Layout.maximumWidth: Theme.px(260)
                }
            }

            Label {
                visible: !root.compact && (root.taskEvent.desc || "") !== ""
                text: root.taskEvent.desc
                font.pixelSize: Theme.px(12)
                color: Theme.textSecondary
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }
    }
}
