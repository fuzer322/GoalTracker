import QtQuick
import QtQuick.Layouts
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
    property bool previewOnly: false

    readonly property color pText: Theme.isColorLight(previewSurface, 0.55) ? "#1f1f1e" : "#f1f5f9"
    readonly property color pElevated: Qt.lighter(previewSurface, previewSurface.hslLightness > 0.5 ? 1.03 : 1.25)
    readonly property color pBorder: Qt.alpha(pText, 0.15)

    signal editRequested
    signal deleteRequested
    signal clicked
    signal editClicked
    signal deleteClicked

    spacing: Theme.px(6)
    implicitWidth: Theme.px(110)
    Layout.preferredWidth: 1
    scale: cardTap.pressed ? 0.97 : 1.0

    Behavior on scale {
        NumberAnimation {
            duration: 110
            easing.type: Easing.OutCubic
        }
    }

    HoverHandler {
        id: cardHover

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        id: cardTap

        onTapped: root.clicked()
    }

    Rectangle {
        id: previewBox

        Layout.fillWidth: true
        implicitHeight: Theme.px(76)
        radius: Theme.px(10)
        color: root.isAddCard ? Theme.surface : root.previewBg
        border.width: Theme.px(2)
        border.color: root.selected ? Theme.accent : (cardHover.hovered ? Theme.textSecondary : Theme.border)

        Behavior on border.color {
            ColorAnimation {
                duration: 150
            }
        }

        Item {
            visible: !root.isAddCard
            anchors.fill: parent
            anchors.margins: Theme.px(7)

            Rectangle {
                id: miniSidebar

                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * 0.26
                radius: Theme.px(5)
                color: root.previewSurface
                border.width: 1
                border.color: root.pBorder

                Column {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: Theme.px(3.5)
                    spacing: Theme.px(2.5)

                    Rectangle {
                        width: parent.width
                        height: Theme.px(7)
                        radius: Theme.px(2)
                        color: root.previewAccent
                    }

                    Rectangle {
                        width: parent.width
                        height: Theme.px(7)
                        radius: Theme.px(2)
                        color: root.pElevated
                        border.width: 1
                        border.color: root.pBorder
                    }

                    Rectangle {
                        width: parent.width
                        height: Theme.px(7)
                        radius: Theme.px(2)
                        color: root.pElevated
                        border.width: 1
                        border.color: root.pBorder
                    }
                }

                Column {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: Theme.px(3.5)
                    spacing: Theme.px(2.5)

                    Rectangle {
                        width: parent.width
                        height: Theme.px(7)
                        radius: Theme.px(2)
                        color: root.pElevated
                        border.width: 1
                        border.color: root.pBorder
                    }

                    Rectangle {
                        width: parent.width
                        height: Theme.px(7)
                        radius: Theme.px(2)
                        color: root.pElevated
                        border.width: 1
                        border.color: root.pBorder
                    }
                }
            }

            Rectangle {
                id: miniDivider

                anchors.left: miniSidebar.right
                anchors.leftMargin: Theme.px(4)
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 1
                color: root.pBorder
            }

            Rectangle {
                anchors.left: miniDivider.right
                anchors.leftMargin: Theme.px(4)
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                radius: Theme.px(5)
                color: root.previewSurface
                border.width: 1
                border.color: root.pBorder

                Rectangle {
                    id: miniAccentBar

                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: Theme.px(5)
                    width: Theme.px(2.5)
                    height: Theme.px(8)
                    radius: width / 2
                    color: root.previewAccent
                }

                Rectangle {
                    anchors.verticalCenter: miniAccentBar.verticalCenter
                    anchors.left: miniAccentBar.right
                    anchors.leftMargin: Theme.px(4)
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.px(5)
                    height: Theme.px(6)
                    radius: height / 2
                    color: Qt.alpha(root.pText, 0.25)
                }

                Rectangle {
                    id: miniHeaderLine

                    anchors.top: miniAccentBar.bottom
                    anchors.topMargin: Theme.px(4)
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: Theme.px(5)
                    height: 1
                    color: root.pBorder
                }

                Rectangle {
                    id: miniBottomLeft

                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.margins: Theme.px(5)
                    width: (parent.width - Theme.px(14)) / 2
                    height: Theme.px(13)
                    radius: Theme.px(3)
                    color: root.pElevated
                    border.width: 1
                    border.color: root.pBorder
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    anchors.margins: Theme.px(5)
                    width: miniBottomLeft.width
                    height: miniBottomLeft.height
                    radius: Theme.px(3)
                    color: root.pElevated
                    border.width: 1
                    border.color: root.pBorder
                }

                Rectangle {
                    anchors.top: miniHeaderLine.bottom
                    anchors.bottom: miniBottomLeft.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: Theme.px(5)
                    anchors.bottomMargin: Theme.px(4)
                    radius: Theme.px(3)
                    color: root.pElevated
                    border.width: 1
                    border.color: root.pBorder
                }
            }
        }

        AppIcon {
            visible: root.isAddCard
            anchors.centerIn: parent
            source: "qrc:/GoalTracker/svg/plus.svg"
            size: Theme.px(24)
            color: cardHover.hovered ? Theme.accent : Theme.textSecondary
        }

        Row {
            id: customActionsRow

            readonly property bool shown: !root.isAddCard && !root.previewOnly && root.isCustom && (cardHover.hovered || editHover.hovered || delHover.hovered)

            anchors.bottom: parent.bottom
            anchors.right: parent.right
            anchors.margins: Theme.px(5)
            spacing: Theme.px(4)
            opacity: shown ? 1.0 : 0.0
            visible: opacity > 0
            scale: shown ? 1.0 : 0.9

            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: 150
                    easing.type: Easing.OutCubic
                }
            }

            Surface {
                width: Theme.px(20)
                height: Theme.px(20)
                radius: Theme.px(5)
                border.width: 1
                border.color: editHover.hovered ? Theme.accent : Theme.border

                HoverHandler {
                    id: editHover

                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: root.editClicked()
                }

                AppIcon {
                    anchors.centerIn: parent
                    source: "qrc:/GoalTracker/svg/edit.svg"
                    size: Theme.px(11)
                    color: Theme.fontColor
                }
            }

            Surface {
                width: Theme.px(20)
                height: Theme.px(20)
                radius: Theme.px(5)
                border.width: 1
                border.color: delHover.hovered ? "#ef4444" : Theme.border

                HoverHandler {
                    id: delHover

                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: root.deleteClicked()
                }

                AppIcon {
                    anchors.centerIn: parent
                    source: "qrc:/GoalTracker/svg/delete.svg"
                    size: Theme.px(11)
                    color: Theme.dangerText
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
    }
}
