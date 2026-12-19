import GoalTracker

Popup {
    id: root

    property var items: []

    width: Theme.px(195)
    padding: Theme.px(4)
    modal: false
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

    background: Surface {
        radius: Theme.px(8)
        color: Theme.surface
        border.width: Theme.px(1)
        border.color: Theme.border
    }

    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0.0
            to: 1.0
            duration: 150
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            property: "y"
            from: root.y - Theme.px(6)
            to: root.y
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    exit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1.0
            to: 0.0
            duration: 120
            easing.type: Easing.InCubic
        }
    }

    contentItem: ColumnLayout {
        spacing: Theme.px(2)

        Repeater {
            model: root.items

            delegate: Item {
                Layout.fillWidth: true
                implicitHeight: modelData.separator ? Theme.px(7) : Theme.px(34)

                Surface {
                    visible: Boolean(modelData.separator)
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: Theme.px(1)
                    color: Theme.border
                }

                AbstractButton {
                    id: menuItem
                    visible: !modelData.separator
                    anchors.fill: parent
                    HoverHandler {
                        cursorShape: Qt.PointingHandCursor
                    }

                    onClicked: {
                        root.close();
                        if (modelData.onTriggered)
                            modelData.onTriggered();
                    }

                    background: Surface {
                        radius: Theme.px(6)
                        color: menuItem.hovered ? (modelData.danger ? Qt.alpha(Theme.danger, 0.14) : Theme.accentSoft) : "transparent"
                    }

                    contentItem: Label {
                        leftPadding: Theme.px(10)
                        rightPadding: Theme.px(10)
                        text: modelData.text || ""
                        font.pixelSize: Theme.px(13)
                        font.weight: menuItem.hovered ? 600 : 500
                        color: menuItem.hovered && modelData.danger ? Theme.dangerText : (modelData.textColor ? modelData.textColor : Theme.fontColor)
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }
}
