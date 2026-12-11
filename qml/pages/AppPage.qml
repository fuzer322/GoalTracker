import GoalTracker

Rectangle {
    id: root

    default property alias content: contentLayout.data
    property alias headerActions: actionsRow.data
    property alias floatingFooter: footerLayer.data
    property string title: ""
    property string subTitle: ""

    radius: Theme.px(8)
    clip: true
    color: Theme.surface
    Behavior on color { ColorAnimation { duration: 150 } }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.px(20)
            Layout.rightMargin: Theme.px(20)
            Layout.topMargin: Theme.px(16)
            Layout.bottomMargin: Theme.px(14)
            visible: root.title !== ""

            Rectangle {
                width: Theme.px(4)
                Layout.preferredHeight: titleCol.implicitHeight
                radius: Theme.px(2)
                color: Theme.accent
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            ColumnLayout {
                id: titleCol
                spacing: Theme.px(2)
                Layout.fillWidth: true

                Label {
                    text: root.title
                    font.pixelSize: Theme.px(20)
                    font.weight: 700
                    color: Theme.fontColor
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                Label {
                    visible: root.subTitle !== ""
                    text: root.subTitle
                    font.pixelSize: Theme.px(12)
                    color: Theme.textSecondary
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
            }
            Item {
                Layout.fillWidth: true;
            }

            RowLayout {
                id: actionsRow
                spacing: Theme.px(8)
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.px(1)
            color: Theme.border
            visible: root.title !== ""
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        Flickable {
            id: flickable
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Theme.px(6)
            Layout.bottomMargin: Theme.px(10)
            clip: true

            contentWidth: width
            readonly property real activeFooterHeight: (footerLayer.children.length > 0 && footerLayer.children[0].visible)
                                                       ? (footerLayer.children[0].height + Theme.px(20))
                                                       : 0
            contentHeight: contentLayout.implicitHeight + Theme.px(40) + activeFooterHeight
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar {
                id: vBar
                readonly property bool needScroll: flickable.contentHeight > flickable.height

                policy: ScrollBar.AsNeeded
                enabled: needScroll
                opacity: needScroll ? 1.0 : 0
                Behavior on opacity { NumberAnimation { duration: 150 } }

                implicitWidth: Theme.px(8)
                padding: Theme.px(2)

                contentItem: Rectangle {
                    radius: width / 2
                    color: vBar.pressed
                           ? Theme.accent
                           : vBar.hovered
                             ? Theme.textSecondary
                             : Theme.border
                    opacity: vBar.pressed || vBar.hovered || flickable.moving ? 1.0 : 0.45

                    Behavior on color { ColorAnimation { duration: 150 } }
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                }

                background: Item {}
            }

            ColumnLayout {
                id: contentLayout
                anchors.top: parent.top
                anchors.topMargin: Theme.px(20)
                anchors.horizontalCenter: parent.horizontalCenter
                width: flickable.width - Theme.px(40)
                spacing: Theme.px(16)
            }
        }
    }
    Item {
        id: footerLayer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theme.px(16)
        height: childrenRect.height
    }
}
