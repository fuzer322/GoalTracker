import GoalTracker

Rectangle {
    id: root

    property string title: ""
    property string subTitle: ""
    property bool clickable: false
    signal clicked()

    default property alias content: contentCol.data

    radius: Theme.px(10)
    color: Theme.elevated
    border.width: Theme.px(1)
    border.color: root.clickable && hoverHandler.hovered ? Theme.accent : Theme.border
    implicitHeight: mainCol.implicitHeight + Theme.px(32)

    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on border.color { ColorAnimation { duration: 150 } }

    HoverHandler {
        id: hoverHandler
        enabled: root.clickable
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    TapHandler {
        enabled: root.clickable
        onTapped: root.clicked()
    }

    ColumnLayout {
        id: mainCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.px(16)
        spacing: Theme.px(14)

        ColumnLayout {
            visible: root.title !== ""
            spacing: Theme.px(2)
            Layout.fillWidth: true

            Label {
                text: root.title
                font.pixelSize: Theme.px(15)
                font.weight: 600
                color: Theme.fontColor
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            Label {
                visible: root.subTitle !== ""
                text: root.subTitle
                font.pixelSize: Theme.px(12)
                color: Theme.textSecondary
                Layout.fillWidth: true
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }

        ColumnLayout {
            id: contentCol
            Layout.fillWidth: true
            spacing: Theme.px(12)
        }
    }
}
