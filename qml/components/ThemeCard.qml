import GoalTracker

ColumnLayout {
    id: root

    property string themeName: ""
    property color previewBg: "#1e2024"
    property color previewSurface: "#282b30"
    property color previewAccent: "#5ba4cf"

    property bool selected: false
    property bool isCustom: false
    property bool isAddCard: false

    signal clicked()
    signal editClicked()
    signal deleteClicked()

    readonly property color pText: (0.299 * previewSurface.r + 0.587 * previewSurface.g + 0.114 * previewSurface.b > 0.55)
                                   ? "#1f1f1e" : "#f1f5f9"
    readonly property color pElevated: Qt.lighter(previewSurface, previewSurface.hslLightness > 0.5 ? 1.03 : 1.25)
    readonly property color pBorder: Qt.alpha(pText, 0.15)

    spacing: Theme.px(6)
    implicitWidth: Theme.px(110)
    Layout.preferredWidth: 1

    HoverHandler {
        id: cardHover
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        onTapped: root.clicked()
    }

    Rectangle {
        id: previewBox
        Layout.fillWidth: true
        implicitHeight: Theme.px(76)
        radius: Theme.px(10)
        color: root.isAddCard ? Theme.surface : root.previewBg
        border.width: Theme.px(2)
        border.color: root.selected
                      ? Theme.accent
                      : cardHover.hovered
                        ? Theme.textSecondary
                        : Theme.border

        Behavior on border.color { ColorAnimation { duration: 150 } }

        Label {
            visible: root.isAddCard
            anchors.centerIn: parent
            text: "+"
            font.pixelSize: Theme.px(28)
            font.weight: 500
            color: cardHover.hovered ? Theme.accent : Theme.textSecondary
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        RowLayout {
            visible: !root.isAddCard
            anchors.fill: parent
            anchors.margins: Theme.px(7)
            spacing: Theme.px(4)

            Rectangle {
                Layout.preferredWidth: parent.width * 0.26
                Layout.fillHeight: true
                radius: Theme.px(5)
                color: root.previewSurface
                border.width: 1
                border.color: root.pBorder

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.px(3.5)
                    spacing: Theme.px(2.5)

                    // Верхние 3 кнопки
                    Rectangle {
                        Layout.fillWidth: true
                        height: Theme.px(8)
                        radius: Theme.px(2.5)
                        color: root.previewAccent
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        height: Theme.px(8)
                        radius: Theme.px(2.5)
                        color: root.pElevated
                        border.width: 1
                        border.color: root.pBorder
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        height: Theme.px(8)
                        radius: Theme.px(2.5)
                        color: root.pElevated
                        border.width: 1
                        border.color: root.pBorder
                    }

                    Item { Layout.fillHeight: true }

                    Rectangle {
                        Layout.fillWidth: true
                        height: Theme.px(8)
                        radius: Theme.px(2.5)
                        color: root.pElevated
                        border.width: 1
                        border.color: root.pBorder
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        height: Theme.px(8)
                        radius: Theme.px(2.5)
                        color: root.pElevated
                        border.width: 1
                        border.color: root.pBorder
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                color: root.pBorder
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.px(5)
                color: root.previewSurface
                border.width: 1
                border.color: root.pBorder

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.px(5)
                    spacing: Theme.px(4)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.px(4)

                        Rectangle {
                            width: Theme.px(2.5)
                            height: Theme.px(8)
                            radius: width / 2
                            color: root.previewAccent
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: Theme.px(6)
                            radius: height / 2
                            color: Qt.alpha(root.pText, 0.25)
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: root.pBorder
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.px(3)
                        color: root.pElevated
                        border.width: 1
                        border.color: root.pBorder
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Theme.px(14)
                        spacing: Theme.px(4)

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Theme.px(3)
                            color: root.pElevated
                            border.width: 1
                            border.color: root.pBorder
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Theme.px(3)
                            color: root.pElevated
                            border.width: 1
                            border.color: root.pBorder
                        }
                    }
                }
            }
        }

        Row {
            visible: !root.isAddCard && root.isCustom && cardHover.hovered
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            anchors.margins: Theme.px(6)
            spacing: Theme.px(4)

            Rectangle {
                width: Theme.px(20)
                height: Theme.px(20)
                radius: Theme.px(5)
                color: Theme.surface
                border.width: 1
                border.color: Theme.border

                Label {
                    anchors.centerIn: parent
                    text: "✎"
                    font.pixelSize: Theme.px(11)
                    color: Theme.fontColor
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.editClicked()
                }
            }

            Rectangle {
                width: Theme.px(20)
                height: Theme.px(20)
                radius: Theme.px(5)
                color: Theme.surface
                border.width: 1
                border.color: Theme.border

                Label {
                    anchors.centerIn: parent
                    text: "✕"
                    font.pixelSize: Theme.px(10)
                    color: "#ef4444"
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.deleteClicked()
                }
            }
        }
    }

    Label {
        Layout.fillWidth: true
        text: root.isAddCard ? "Добавить" : root.themeName
        font.pixelSize: Theme.px(12)
        font.weight: root.selected ? 600 : 500
        color: root.selected ? Theme.accent : Theme.textSecondary
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        Behavior on color { ColorAnimation { duration: 150 } }
    }
}
