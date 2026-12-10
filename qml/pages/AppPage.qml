import GoalTracker

Rectangle {
    id: root

    default property alias content: contentLayout.data
    property string title: ""
    radius: Theme.px(8)
    color: Theme.surface
    clip: true
    Behavior on color { ColorAnimation { duration: 150 } }
    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: Theme.px(20)
            Layout.bottomMargin: Theme.px(12)
            visible: root.title !== ""

            Label {
                text: root.title
                font.pixelSize: Theme.px(24)
                font.weight: 700
                color: Theme.fontColor
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.px(1)
            color: Theme.border
            visible: root.title !== ""
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth

            Item {
                width: parent.width
                implicitHeight: contentLayout.implicitHeight + Theme.px(40)

                ColumnLayout {
                    id: contentLayout
                    anchors.top: parent.top
                    anchors.topMargin: Theme.px(20)
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - Theme.px(40)
                    spacing: Theme.px(16)
                }
            }
        }
    }
}
