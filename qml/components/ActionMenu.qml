import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import GoalTracker

QQC.Popup {
    id: root

    property var items: []
    property real anchorHeight: parent ? parent.height : Theme.px(38)

    signal triggered(var itemData)

    y: root.anchorHeight + Theme.px(4)
    padding: Theme.px(5)

    background: Surface {
        radius: Theme.px(10)
        color: Theme.elevated
        border.width: Theme.px(1)
        border.color: Theme.border
    }

    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0.0
            to: 1.0
            duration: 140
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            property: "y"
            from: root.anchorHeight - Theme.px(4)
            to: root.anchorHeight + Theme.px(4)
            duration: 150
            easing.type: Easing.OutCubic
        }
    }

    exit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1.0
            to: 0.0
            duration: 110
            easing.type: Easing.InCubic
        }
    }

    contentItem: ColumnLayout {
        spacing: Theme.px(3)

        Repeater {
            model: root.items

            delegate: ColumnLayout {
                readonly property bool isDanger: Boolean(modelData.danger)
                readonly property string iconSource: modelData.icon || ""

                Layout.fillWidth: true
                spacing: Theme.px(3)

                Surface {
                    visible: isDanger
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.px(1)
                    radius: 0
                    color: Theme.border
                }

                QQC.AbstractButton {
                    id: menuItemBtn

                    Layout.fillWidth: true
                    implicitHeight: Theme.px(33)

                    onClicked: {
                        root.close();
                        root.triggered(modelData);
                    }

                    HoverHandler {
                        cursorShape: Qt.PointingHandCursor
                    }

                    background: Surface {
                        radius: Theme.px(6)
                        color: menuItemBtn.hovered ? (isDanger ? Qt.alpha(Theme.danger, 0.14) : Theme.accentSoft) : "transparent"
                    }

                    contentItem: RowLayout {
                        spacing: Theme.px(8)

                        AppIcon {
                            visible: iconSource !== ""
                            Layout.leftMargin: Theme.px(8)
                            source: iconSource
                            size: Theme.px(14)
                            color: isDanger ? Theme.dangerText : Theme.fontColor
                        }

                        Label {
                            Layout.fillWidth: true
                            Layout.leftMargin: iconSource === "" ? Theme.px(10) : 0
                            Layout.rightMargin: Theme.px(10)
                            text: modelData.label || ""
                            font.pixelSize: Theme.px(13)
                            font.weight: 500
                            color: isDanger ? Theme.dangerText : Theme.fontColor
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }
        }
    }
}
