import QtQuick
import QtQuick.Layouts
import GoalTracker

Surface {
    id: root

    property string title: ""
    property string subTitle: ""
    property bool clickable: false

    default property alias content: contentCol.data

    signal clicked

    clip: true
    radius: Theme.px(10)
    color: Theme.elevated
    border.width: Theme.px(1)
    border.color: root.clickable && hoverHandler.hovered ? Theme.accent : Theme.border
    implicitHeight: mainCol.implicitHeight + Theme.px(32)
    scale: root.clickable && cardTap.pressed ? 0.985 : 1.0

    Behavior on scale {
        NumberAnimation {
            duration: 110
            easing.type: Easing.OutCubic
        }
    }

    HoverHandler {
        id: hoverHandler

        enabled: root.clickable
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    TapHandler {
        id: cardTap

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
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.maximumWidth: mainCol.width
            }

            Label {
                visible: root.subTitle !== ""
                text: root.subTitle
                font.pixelSize: Theme.px(12)
                color: Theme.textSecondary
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                Layout.maximumWidth: mainCol.width
            }
        }

        ColumnLayout {
            id: contentCol

            Layout.fillWidth: true
            spacing: Theme.px(12)
        }
    }
}
