import QtQuick
import GoalTracker

Surface {
    id: root
    enabled: !navigationLocked

    property var goalModel
    property int selectedGoalId: -1

    property bool navigationLocked: false
    property bool collapsed: SettingsManager.sidebarCollapsed
    property bool manualResize: false
    property real expandedWidth: Theme.px(192)

    readonly property real minExpandedWidth: Theme.px(160)
    property real maxExpandedWidth: Theme.px(280)
    readonly property real collapsedWidth: Theme.px(66)

    property real targetWidth: root.collapsed ? collapsedWidth : Math.max(minExpandedWidth, Math.min(expandedWidth, maxExpandedWidth))
    Behavior on targetWidth {
        enabled: !root.manualResize
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    implicitWidth: root.targetWidth
    Layout.preferredWidth: root.targetWidth
    Layout.minimumWidth: root.targetWidth

    implicitHeight: content.implicitHeight + Theme.px(24)
    radius: Theme.px(8)
    clip: true

    property int currentIndex: 0
    signal pageSelected(int index)
    signal goalSelected(int goalId)
    signal createGoalRequested
    signal exitRequest

    property var activeGoalsList: []

    function rebuildTree() {
        if (!root.goalModel) {
            root.activeGoalsList = [];
            return;
        }
        var list = [];
        var count = root.goalModel.rowCount();
        for (var i = 0; i < count; i++) {
            var idx = root.goalModel.index(i, 0);
            var status = root.goalModel.data(idx, GoalModel.StatusRole);
            var isArchived = Boolean(root.goalModel.data(idx, GoalModel.IsArchivedRole));
            if (status === "Активна" && !isArchived) {
                list.push({
                    id: root.goalModel.data(idx, GoalModel.IdRole),
                    title: root.goalModel.data(idx, GoalModel.TitleRole),
                    deadline: root.goalModel.data(idx, GoalModel.DeadlineRole)
                });
            }
        }
        list.sort(function (a, b) {
            return (a.deadline || "").localeCompare(b.deadline || "");
        });
        root.activeGoalsList = list;
    }

    Component.onCompleted: rebuildTree()
    onGoalModelChanged: rebuildTree()

    Connections {
        target: root.goalModel
        function onModelReset() {
            root.rebuildTree();
        }
        function onDataChanged() {
            root.rebuildTree();
        }
    }

    readonly property bool treeExpanded: !root.collapsed && root.currentIndex === 2

    ColumnLayout {
        id: content

        anchors.fill: parent
        anchors.margins: Theme.px(12)
        spacing: Theme.px(2)

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.px(6)

            NavButton {
                icon.source: "qrc:/GoalTracker/svg/dashboard.svg"
                text: "Дашборд"
                selected: root.currentIndex === 0
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: root.pageSelected(0)
            }

            NavButton {
                icon.source: "qrc:/GoalTracker/svg/calendar.svg"
                text: "Календарь"
                selected: root.currentIndex === 1
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: root.pageSelected(1)
            }

            NavButton {
                icon.source: "qrc:/GoalTracker/svg/goals.svg"
                text: "Цели"
                selected: root.currentIndex === 2
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: root.pageSelected(2)
            }

            Surface {
                id: goalsTreeContainer
                Layout.fillWidth: true
                Layout.preferredHeight: root.treeExpanded ? (treeCol.implicitHeight + Theme.px(10)) : 0
                opacity: root.treeExpanded ? 1.0 : 0.0
                visible: Layout.preferredHeight > 0.5
                clip: true
                radius: Theme.px(8)
                color: Theme.elevated
                border.width: Theme.px(1)
                border.color: Theme.border

                Behavior on Layout.preferredHeight {
                    NumberAnimation {
                        duration: 220
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 160
                    }
                }

                ColumnLayout {
                    id: treeCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.px(5)
                    spacing: Theme.px(2)

                    Repeater {
                        model: root.activeGoalsList

                        delegate: Item {
                            id: treeItem
                            Layout.fillWidth: true
                            implicitHeight: Theme.px(30)

                            readonly property bool isCurrentGoal: root.selectedGoalId === modelData.id

                            HoverHandler {
                                id: itemHover
                                cursorShape: root.navigationLocked ? Qt.ArrowCursor : Qt.PointingHandCursor
                            }

                            TapHandler {
                                enabled: !root.navigationLocked
                                onTapped: root.goalSelected(modelData.id)
                            }

                            Canvas {
                                id: branchCanvas
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Theme.px(18)

                                property color lineColor: treeItem.isCurrentGoal ? Theme.accent : Qt.alpha(Theme.fontColor, 0.25)
                                onLineColorChanged: requestPaint()
                                onWidthChanged: requestPaint()
                                onHeightChanged: requestPaint()

                                onPaint: {
                                    var ctx = getContext("2d");
                                    ctx.clearRect(0, 0, width, height);
                                    ctx.strokeStyle = lineColor;
                                    ctx.lineWidth = Math.max(1.5, Theme.px(1.5));
                                    ctx.lineCap = "round";

                                    var x = Math.round(width * 0.45);
                                    var midY = Math.round(height * 0.5);
                                    var r = Math.min(Theme.px(5), width - x - 2, height * 0.4);

                                    ctx.beginPath();
                                    ctx.moveTo(x, 0);
                                    ctx.lineTo(x, height);
                                    ctx.stroke();

                                    ctx.beginPath();
                                    ctx.moveTo(x, midY - r);
                                    ctx.quadraticCurveTo(x, midY, x + r, midY);
                                    ctx.lineTo(width - Theme.px(2), midY);
                                    ctx.stroke();
                                }
                            }

                            Surface {
                                anchors.left: branchCanvas.right
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                height: Theme.px(26)
                                radius: Theme.px(6)
                                color: treeItem.isCurrentGoal ? Theme.accentSoft : (itemHover.hovered && !root.navigationLocked ? Qt.alpha(Theme.fontColor, 0.06) : "transparent")

                                Label {
                                    anchors.fill: parent
                                    leftPadding: Theme.px(6)
                                    rightPadding: Theme.px(6)
                                    text: modelData.title
                                    font.pixelSize: Theme.px(12)
                                    font.weight: treeItem.isCurrentGoal ? 600 : 400
                                    color: treeItem.isCurrentGoal ? Theme.accent : Theme.fontColor
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    Item {
                        id: createTreeItem
                        Layout.fillWidth: true
                        implicitHeight: Theme.px(30)

                        HoverHandler {
                            id: createHover
                            cursorShape: root.navigationLocked ? Qt.ArrowCursor : Qt.PointingHandCursor
                        }

                        TapHandler {
                            enabled: !root.navigationLocked
                            onTapped: root.createGoalRequested()
                        }

                        Canvas {
                            id: lastBranchCanvas
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: Theme.px(18)
                            property color lineColor: Qt.alpha(Theme.accent, 0.75)
                            onLineColorChanged: requestPaint()
                            onWidthChanged: requestPaint()
                            onHeightChanged: requestPaint()

                            onPaint: {
                                var ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                ctx.strokeStyle = lineColor;
                                ctx.lineWidth = Math.max(1.5, Theme.px(1.5));
                                ctx.lineCap = "round";
                                var x = Math.round(width * 0.45);
                                var midY = Math.round(height * 0.5);
                                var r = Math.min(Theme.px(5), width - x - 2, height * 0.4);
                                ctx.beginPath();
                                ctx.moveTo(x, 0);
                                ctx.lineTo(x, midY - r);
                                ctx.quadraticCurveTo(x, midY, x + r, midY);
                                ctx.lineTo(width - Theme.px(2), midY);
                                ctx.stroke();
                            }
                        }

                        Surface {
                            anchors.left: lastBranchCanvas.right
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: Theme.px(26)
                            radius: Theme.px(6)
                            color: createHover.hovered && !root.navigationLocked ? Theme.accentSoft : "transparent"

                            Label {
                                anchors.fill: parent
                                leftPadding: Theme.px(6)
                                rightPadding: Theme.px(6)
                                text: "+ Создать цель"
                                font.pixelSize: Theme.px(12)
                                font.weight: 600
                                color: Theme.accent
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.px(6)

            NavButton {
                icon.source: "qrc:/GoalTracker/svg/settings.svg"
                text: "Настройки"
                selected: root.currentIndex === 3
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: root.pageSelected(3)
            }

            NavButton {
                icon.source: "qrc:/GoalTracker/svg/exit.svg"
                text: "Выход"
                compact: root.collapsed
                Layout.fillWidth: true
                onClicked: root.exitRequest()
            }
        }
    }
}
