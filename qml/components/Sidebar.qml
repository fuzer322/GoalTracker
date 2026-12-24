import QtQuick
import QtQuick.Layouts
import GoalTracker

Surface {
    id: root

    property var goalModel
    property int selectedGoalId: -1
    property bool navigationLocked: false
    property bool collapsed: SettingsManager.sidebarCollapsed
    property bool manualResize: false
    property real expandedWidth: Theme.px(192)
    property real maxExpandedWidth: Theme.px(280)
    property int currentIndex: 0
    property var activeGoalsList: []

    property real targetWidth: root.collapsed ? collapsedWidth : Math.max(minExpandedWidth, Math.min(expandedWidth, maxExpandedWidth))
    readonly property real minExpandedWidth: Theme.px(160)
    readonly property real collapsedWidth: Theme.px(66)
    readonly property bool treeExpanded: !root.collapsed && root.currentIndex === 2

    signal pageSelected(int index)
    signal goalSelected(int goalId)
    signal createGoalRequested
    signal exitRequest

    enabled: !navigationLocked
    implicitWidth: root.targetWidth
    Layout.preferredWidth: root.targetWidth
    Layout.minimumWidth: root.targetWidth
    implicitHeight: content.implicitHeight + Theme.px(24)
    radius: Theme.px(8)
    clip: true

    Component.onCompleted: rebuildTree()
    onGoalModelChanged: rebuildTree()

    Behavior on targetWidth {
        enabled: !root.manualResize
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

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

    Connections {
        target: root.goalModel

        function onModelReset() {
            root.rebuildTree();
        }

        function onDataChanged() {
            root.rebuildTree();
        }
    }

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
                opacity: root.treeExpanded ? (root.navigationLocked ? 0.45 : 1.0) : 0.0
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

                Item {
                    id: treeWrapper

                    property real stemX: Math.round(Theme.px(7))
                    property real lineW: Math.max(1.5, Theme.px(1.5))
                    property real curveR: Math.round(Theme.px(5))
                    property real branchEndX: Math.round(Theme.px(18))
                    property color branchColor: Qt.rgba(Theme.elevated.r * 0.76 + Theme.fontColor.r * 0.24, Theme.elevated.g * 0.76 + Theme.fontColor.g * 0.24, Theme.elevated.b * 0.76 + Theme.fontColor.b * 0.24, 1.0)

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.px(5)
                    implicitHeight: treeCol.implicitHeight

                    Rectangle {
                        visible: root.activeGoalsList.length > 0
                        x: treeWrapper.stemX
                        y: 0
                        width: treeWrapper.lineW
                        height: Math.max(0, treeCol.height - Theme.px(32) - Theme.px(15) - treeWrapper.curveR)
                        color: treeWrapper.branchColor
                    }

                    ColumnLayout {
                        id: treeCol

                        anchors.left: parent.left
                        anchors.right: parent.right
                        spacing: Theme.px(2)

                        Repeater {
                            model: {
                                var items = [];
                                for (var i = 0; i < root.activeGoalsList.length; i++) {
                                    items.push({
                                        id: root.activeGoalsList[i].id,
                                        title: root.activeGoalsList[i].title,
                                        isCreate: false
                                    });
                                }
                                items.push({
                                    id: -1,
                                    title: "+ Создать цель",
                                    isCreate: true
                                });
                                return items;
                            }

                            delegate: Item {
                                id: treeItem

                                property bool isCurrentGoal: !modelData.isCreate && root.selectedGoalId === modelData.id

                                Layout.fillWidth: true
                                implicitHeight: Theme.px(30)

                                HoverHandler {
                                    id: itemHover

                                    cursorShape: root.navigationLocked ? Qt.ArrowCursor : Qt.PointingHandCursor
                                }

                                TapHandler {
                                    id: itemTap

                                    enabled: !root.navigationLocked
                                    onTapped: {
                                        if (modelData.isCreate) {
                                            root.createGoalRequested();
                                        } else {
                                            root.goalSelected(modelData.id);
                                        }
                                    }
                                }

                                Item {
                                    id: branchCurve

                                    visible: !modelData.isCreate
                                    x: treeWrapper.stemX
                                    y: Math.round(parent.height * 0.5) - treeWrapper.curveR
                                    width: treeWrapper.branchEndX - x
                                    height: treeWrapper.curveR + treeWrapper.lineW
                                    clip: true

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.bottom: parent.bottom
                                        width: parent.width + treeWrapper.curveR
                                        height: parent.height + treeWrapper.curveR
                                        radius: treeWrapper.curveR
                                        color: "transparent"
                                        border.width: treeWrapper.lineW
                                        border.color: treeWrapper.branchColor
                                    }
                                }

                                Surface {
                                    anchors.left: branchCurve.right
                                    anchors.leftMargin: Theme.px(4)
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: Theme.px(26)
                                    radius: Theme.px(6)
                                    color: treeItem.isCurrentGoal ? Theme.accentSoft : (itemTap.pressed && !root.navigationLocked ? Qt.alpha(Theme.fontColor, 0.12) : (itemHover.hovered && !root.navigationLocked ? (modelData.isCreate ? Theme.accentSoft : Qt.alpha(Theme.fontColor, 0.06)) : "transparent"))
                                    scale: itemTap.pressed && !root.navigationLocked ? 0.97 : 1.0

                                    Behavior on scale {
                                        NumberAnimation {
                                            duration: 110
                                            easing.type: Easing.OutCubic
                                        }
                                    }

                                    Label {
                                        anchors.fill: parent
                                        leftPadding: Theme.px(6)
                                        rightPadding: Theme.px(6)
                                        text: modelData.title
                                        font.pixelSize: Theme.px(12)
                                        font.weight: (treeItem.isCurrentGoal || modelData.isCreate) ? 600 : 400
                                        color: (treeItem.isCurrentGoal || modelData.isCreate) ? Theme.accent : Theme.fontColor
                                        verticalAlignment: Text.AlignVCenter
                                        elide: Text.ElideRight
                                    }
                                }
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
