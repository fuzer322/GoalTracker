import GoalTracker

Item {
    id: root

    property var panel
    property var leftPanel
    property var windowRef

    Layout.preferredWidth: Theme.px(8)
    Layout.fillHeight: true

    Surface {
        width: Math.round(Theme.px(1))
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        color: dividerArea.containsMouse || dividerArea.pressed ? Theme.accent : Theme.border
    }

    MouseArea {
        id: dividerArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.SplitHCursor

        property real pressGlobalX: 0
        property real pressStartWidth: 0

        readonly property real minWidth: root.panel ? root.panel.Layout.minimumWidth : Theme.px(300)
        readonly property real panelMax: (root.panel && root.panel.Layout.maximumWidth > 0 && root.panel.Layout.maximumWidth < Infinity)
                                         ? root.panel.Layout.maximumWidth
                                         : Theme.px(550)

        readonly property real availableMax: (root.windowRef && root.leftPanel)
                                             ? (root.windowRef.width - root.leftPanel.Layout.minimumWidth - root.width - Theme.px(16)) // 16 = два spacing по 8px
                                             : panelMax

        readonly property real maxWidth: Math.max(minWidth, Math.min(panelMax, availableMax))

        onPressed: function(mouse) {
            if (root.windowRef && root.panel) {
                pressGlobalX = mapToItem(root.windowRef, mouse.x, 0).x
                pressStartWidth = root.panel.width
            }
        }

        onPositionChanged: function(mouse) {
            if (!pressed || !root.windowRef || !root.panel) return

            let currentGlobalX = mapToItem(root.windowRef, mouse.x, 0).x
            let delta = pressGlobalX - currentGlobalX
            let virtualWidth = pressStartWidth + delta

            root.panel.Layout.preferredWidth = Math.round(Math.max(minWidth, Math.min(maxWidth, virtualWidth)))
        }
    }
}
