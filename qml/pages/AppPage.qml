import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import GoalTracker

Surface {
    id: root

    property bool contentLocked: false
    property string title: ""
    property string subTitle: ""
    property bool fillViewport: false

    default property alias content: contentLayout.data
    property alias headerActions: actionsRow.data
    property alias floatingFooter: footerLayer.data
    property alias overlayContent: overlayLayer.data

    clip: true

    function scrollToItem(targetItem) {
        if (!targetItem || !flickable)
            return;
        var mapped = targetItem.mapToItem(contentLayout, 0, 0);
        var itemCenterY = mapped.y + Theme.px(20) + targetItem.height * 0.5;
        var targetY = itemCenterY - flickable.height * 0.5;
        var maxScroll = Math.max(0, flickable.contentHeight - flickable.height);
        scrollAnim.to = Math.max(0, Math.min(maxScroll, targetY));
        scrollAnim.restart();
    }

    NumberAnimation {
        id: scrollAnim

        target: flickable
        property: "contentY"
        duration: 340
        easing.type: Easing.OutCubic
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        enabled: !root.contentLocked
        opacity: root.contentLocked ? 0.45 : 1.0
        layer.enabled: opacity < 1.0

        Behavior on opacity {
            NumberAnimation {
                duration: 150
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.px(20)
            Layout.rightMargin: Theme.px(20)
            Layout.topMargin: Theme.px(16)
            Layout.bottomMargin: Theme.px(14)
            visible: root.title !== ""

            Surface {
                width: Theme.px(4)
                Layout.preferredHeight: titleCol.implicitHeight
                radius: Theme.px(2)
                color: Theme.accent
            }

            ColumnLayout {
                id: titleCol

                Layout.fillWidth: true
                spacing: Theme.px(2)

                Label {
                    text: root.title
                    font.pixelSize: Theme.px(20)
                    font.weight: 700
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Label {
                    visible: root.subTitle !== ""
                    text: root.subTitle
                    font.pixelSize: Theme.px(12)
                    color: Theme.textSecondary
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }
            }

            RowLayout {
                id: actionsRow

                spacing: Theme.px(8)
            }
        }

        Surface {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.px(1)
            radius: 0
            color: Theme.border
            visible: root.title !== ""
        }

        Flickable {
            id: flickable

            property real activeFooterHeight: footerLayer.childrenRect.height > 0 ? (footerLayer.childrenRect.height + Theme.px(20)) : 0

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Theme.px(6)
            Layout.bottomMargin: Theme.px(10)
            clip: true
            contentWidth: width
            contentHeight: contentLayout.implicitHeight + Theme.px(40) + activeFooterHeight
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar {
                id: vBar

                property bool needScroll: flickable.contentHeight > flickable.height

                policy: ScrollBar.AsNeeded
                enabled: needScroll
                opacity: needScroll ? 1.0 : 0
                implicitWidth: Theme.px(8)
                padding: Theme.px(2)

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                    }
                }

                contentItem: Rectangle {
                    radius: width / 2
                    color: vBar.pressed ? Theme.accent : vBar.hovered ? Theme.textSecondary : Theme.border
                    opacity: vBar.pressed || vBar.hovered || flickable.moving ? 1.0 : 0.45

                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 150
                        }
                    }
                }

                background: Item {}
            }

            ColumnLayout {
                id: contentLayout

                anchors.top: parent.top
                anchors.topMargin: Theme.px(20)
                anchors.horizontalCenter: parent.horizontalCenter
                width: flickable.width - Theme.px(40)
                height: root.fillViewport ? Math.max(Theme.px(320), flickable.height - Theme.px(40)) : implicitHeight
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

    Item {
        id: overlayLayer

        anchors.fill: parent
    }
}
