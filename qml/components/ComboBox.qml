import QtQuick
import QtQuick.Controls as QQC
import GoalTracker

QQC.ComboBox {
    id: root

    implicitHeight: Theme.px(38)
    implicitWidth: Theme.px(170)
    opacity: root.enabled ? 1.0 : 0.45

    HoverHandler {
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    delegate: QQC.ItemDelegate {
        required property int index

        width: ListView.view.width
        height: Theme.px(34)
        highlighted: root.highlightedIndex === index

        contentItem: Label {
            text: root.textAt(index)
            font.pixelSize: Theme.px(13)
            font.weight: highlighted ? 600 : 400
            color: highlighted ? Theme.accentText : Theme.fontColor
            verticalAlignment: Text.AlignVCenter
        }

        background: Surface {
            radius: Theme.px(6)
            color: highlighted ? Theme.accent : (hovered ? Theme.accentSoft : "transparent")
        }
    }

    indicator: AppIcon {
        anchors.right: parent.right
        anchors.rightMargin: Theme.px(12)
        anchors.verticalCenter: parent.verticalCenter
        source: "qrc:/GoalTracker/svg/chevron-down.svg"
        size: Theme.px(14)
        color: root.popup.visible ? Theme.accent : Theme.textSecondary
        rotation: root.popup.visible ? 180 : 0

        Behavior on rotation {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
    }

    contentItem: Label {
        leftPadding: Theme.px(12)
        rightPadding: Theme.px(28)
        text: root.displayText
        font.pixelSize: Theme.px(13)
        font.weight: 500
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Surface {
        border.width: Theme.px(2)
        border.color: root.popup.visible || root.hovered ? Theme.accent : Theme.border
    }

    popup: QQC.Popup {
        y: root.height + Theme.px(4)
        width: root.width
        padding: Theme.px(4)

        contentItem: ListView {
            clip: true
            implicitHeight: Math.min(contentHeight, Theme.px(240))
            model: root.popup.visible ? root.delegateModel : null
            currentIndex: root.highlightedIndex
            boundsBehavior: Flickable.StopAtBounds
        }

        background: Surface {
            border.width: Theme.px(1)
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
                from: root.height - Theme.px(4)
                to: root.height + Theme.px(4)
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

            NumberAnimation {
                property: "y"
                from: root.height + Theme.px(4)
                to: root.height - Theme.px(2)
                duration: 120
                easing.type: Easing.InCubic
            }
        }
    }
}
