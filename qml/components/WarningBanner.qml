import GoalTracker

Surface {
    id: root

    property string message: ""
    signal dismissed

    visible: root.message !== ""
    implicitHeight: row.implicitHeight + Theme.px(20)
    radius: Theme.px(10)
    color: Qt.alpha(Theme.deadline, 0.14)
    border.width: Theme.px(1)
    border.color: Theme.deadline

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: Theme.px(10)
        spacing: Theme.px(10)

        Label {
            text: "⚠ " + root.message
            font.pixelSize: Theme.px(13)
            font.weight: 500
            color: Theme.deadlineText
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        But {
            implicitWidth: Theme.px(32)
            implicitHeight: Theme.px(28)
            text: "✕"
            onClicked: root.dismissed()
        }
    }
}
