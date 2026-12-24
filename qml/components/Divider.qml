import QtQuick
import QtQuick.Layouts
import GoalTracker

Item {
    id: root

    property var sidebar
    property var windowRef

    Layout.preferredWidth: Theme.px(8)
    Layout.fillHeight: true

    Surface {
        width: Theme.px(1)
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        color: dividerArea.containsMouse || dividerArea.pressed ? Theme.accent : Theme.border
    }

    MouseArea {
        id: dividerArea

        property real pressGlobalX: 0
        property real pressStartWidth: 0
        readonly property real snapThreshold: Theme.px(125)

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.SplitHCursor

        onPressed: function (mouse) {
            pressGlobalX = mapToItem(root.windowRef, mouse.x, 0).x;
            pressStartWidth = root.sidebar.width;
        }

        onPositionChanged: function (mouse) {
            if (!pressed)
                return;
            let currentGlobalX = mapToItem(root.windowRef, mouse.x, 0).x;
            let virtualWidth = pressStartWidth + (currentGlobalX - pressGlobalX);

            if (virtualWidth < snapThreshold) {
                if (!root.sidebar.collapsed) {
                    root.sidebar.manualResize = false;
                    root.sidebar.collapsed = true;
                }
            } else {
                let clamped = Math.max(root.sidebar.minExpandedWidth, Math.min(root.sidebar.maxExpandedWidth, virtualWidth));
                if (root.sidebar.collapsed) {
                    root.sidebar.manualResize = false;
                    root.sidebar.expandedWidth = clamped;
                    root.sidebar.collapsed = false;
                } else {
                    root.sidebar.manualResize = true;
                    root.sidebar.expandedWidth = clamped;
                }
            }
        }

        onReleased: root.sidebar.manualResize = false

        onDoubleClicked: {
            root.sidebar.manualResize = false;
            root.sidebar.collapsed = !root.sidebar.collapsed;
        }
    }
}
