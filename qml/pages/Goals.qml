import GoalTracker

Item {
    id: root
    clip: true

    property var goalModel
    property int selectedGoalId: -1
    property bool editorOpen: false
    readonly property bool isEditingGoal: root.editorOpen && goalEditor.editMode

    readonly property bool showCreated: SettingsManager.filterCreated
    readonly property bool showActive: SettingsManager.filterActive
    readonly property bool showCompleted: SettingsManager.filterCompleted
    readonly property bool showCancelled: SettingsManager.filterCancelled
    readonly property bool showArchived: SettingsManager.filterArchived

    property int sortMode: 0
    property bool sortAscending: true

    property var groupedSections: []

    function openEditor(goalId) {
        root.selectedGoalId = goalId;
        root.editorOpen = true;
    }

    function closeEditor() {
        root.editorOpen = false;
        root.selectedGoalId = -1;
    }

    function openGoalAndTask(goalId, taskId) {
        root.openEditor(goalId);
        goalEditor.openTaskForEditById(taskId);
    }

    function createNewGoalAndEdit() {
        if (!root.goalModel)
            return;
        var nextYear = new Date().getFullYear() + 1;
        let newId = root.goalModel.addNewGoal("Новая цель", "", nextYear + ".12.31 23:59");
        if (newId !== -1) {
            root.openEditor(newId);
            goalEditor.enterEditMode();
        }
    }

    function parseDate(str) {
        if (!str)
            return null;
        var parts = str.split(/[.\s:]/);
        if (parts.length < 3)
            return null;
        return new Date(parseInt(parts[0]), parseInt(parts[1]) - 1, parseInt(parts[2]), parts[3] ? parseInt(parts[3]) : 23, parts[4] ? parseInt(parts[4]) : 59);
    }

    function sortGoalList(list) {
        var dir = root.sortAscending ? 1 : -1;
        return list.slice().sort(function (a, b) {
            if (root.sortMode === 0) {
                var da = parseDate(a.deadline);
                var db = parseDate(b.deadline);
                var ta = da ? da.getTime() : 0;
                var tb = db ? db.getTime() : 0;
                return (ta - tb) * dir;
            } else if (root.sortMode === 1) {
                return (a.progress - b.progress) * dir;
            } else {
                return a.title.localeCompare(b.title) * dir;
            }
        });
    }

    function rebuildGroups() {
        if (!root.goalModel)
            return;
        var createdList = [];
        var activeList = [];
        var completedList = [];
        var cancelledList = [];
        var archivedList = [];

        var count = root.goalModel.rowCount();
        for (var i = 0; i < count; i++) {
            var idx = root.goalModel.index(i, 0);
            var isArchived = Boolean(root.goalModel.data(idx, GoalModel.IsArchivedRole));
            var status = root.goalModel.data(idx, GoalModel.StatusRole);

            var g = {
                id: root.goalModel.data(idx, GoalModel.IdRole),
                title: root.goalModel.data(idx, GoalModel.TitleRole),
                desc: root.goalModel.data(idx, GoalModel.DescRole),
                startDate: root.goalModel.data(idx, GoalModel.StartDateRole),
                deadline: root.goalModel.data(idx, GoalModel.DeadlineRole),
                status: status,
                isArchived: isArchived,
                progress: root.goalModel.data(idx, GoalModel.ProgressRole),
                tasks: root.goalModel.data(idx, GoalModel.TasksRole) || []
            };

            if (isArchived) {
                archivedList.push(g);
            } else if (status === "Активна") {
                activeList.push(g);
            } else if (status === "Завершена") {
                completedList.push(g);
            } else if (status === "Отменена") {
                cancelledList.push(g);
            } else {
                createdList.push(g);
            }
        }

        var sections = [];

        if (root.showActive) {
            sections.push({
                key: "active",
                label: "Активные",
                items: sortGoalList(activeList)
            });
        }
        if (root.showCreated) {
            sections.push({
                key: "created",
                label: "Созданные",
                items: sortGoalList(createdList)
            });
        }
        if (root.showCompleted) {
            sections.push({
                key: "completed",
                label: "Завершённые",
                items: sortGoalList(completedList)
            });
        }
        if (root.showCancelled) {
            sections.push({
                key: "cancelled",
                label: "Отменённые",
                items: sortGoalList(cancelledList)
            });
        }
        if (root.showArchived) {
            sections.push({
                key: "archived",
                label: "Архивированные",
                items: sortGoalList(archivedList)
            });
        }

        root.groupedSections = sections;
    }

    Component.onCompleted: rebuildGroups()
    onGoalModelChanged: rebuildGroups()
    onShowCreatedChanged: rebuildGroups()
    onShowActiveChanged: rebuildGroups()
    onShowCompletedChanged: rebuildGroups()
    onShowCancelledChanged: rebuildGroups()
    onShowArchivedChanged: rebuildGroups()
    onSortModeChanged: rebuildGroups()
    onSortAscendingChanged: rebuildGroups()

    Connections {
        target: root.goalModel

        function onModelReset() {
            root.rebuildGroups();
        }

        function onDataChanged() {
            root.rebuildGroups();
        }
    }

    AppPage {
        id: listPage
        anchors.fill: parent
        opacity: !root.editorOpen ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        title: "Цели"
        subTitle: "Управление целями, статусами и этапами достижения"

        headerActions: But {
            text: "+ Создать цель"
            primary: true
            onClicked: root.createNewGoalAndEdit()
        }

        SectionCard {
            Layout.fillWidth: true
            title: "Фильтры и сортировка"

            Flow {
                Layout.fillWidth: true
                spacing: Theme.px(16)

                Checkbox {
                    text: "Активные"
                    checked: root.showActive
                    onClicked: SettingsManager.filterActive = !SettingsManager.filterActive
                }

                Checkbox {
                    text: "Созданные"
                    checked: root.showCreated
                    onClicked: SettingsManager.filterCreated = !SettingsManager.filterCreated
                }

                Checkbox {
                    text: "Завершённые"
                    checked: root.showCompleted
                    onClicked: SettingsManager.filterCompleted = !SettingsManager.filterCompleted
                }

                Checkbox {
                    text: "Отменённые"
                    checked: root.showCancelled
                    onClicked: SettingsManager.filterCancelled = !SettingsManager.filterCancelled
                }

                Checkbox {
                    text: "Архивированы"
                    checked: root.showArchived
                    onClicked: SettingsManager.filterArchived = !SettingsManager.filterArchived
                }
            }

            Surface {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.px(1)
                radius: 0
                color: Theme.border
            }

            Flow {
                Layout.fillWidth: true
                spacing: Theme.px(8)

                ComboBox {
                    implicitWidth: Theme.px(165)
                    model: ["По сроку", "По прогрессу", "По названию"]
                    currentIndex: root.sortMode
                    onActivated: function (idx) {
                        root.sortMode = idx;
                    }
                }

                But {
                    implicitWidth: Theme.px(38)
                    implicitHeight: Theme.px(38)
                    leftPadding: 0
                    rightPadding: 0

                    AppIcon {
                        anchors.centerIn: parent
                        source: root.sortAscending ? "qrc:/GoalTracker/svg/sort-asc.svg" : "qrc:/GoalTracker/svg/sort-desc.svg"
                        size: Theme.px(18)
                        color: Theme.fontColor
                    }

                    onClicked: root.sortAscending = !root.sortAscending
                }
            }
        }

        Repeater {
            model: root.groupedSections

            delegate: ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(12)

                readonly property var sectionItems: modelData.items

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.px(4)
                    spacing: Theme.px(12)

                    Surface {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Theme.px(1)
                        radius: 0
                        color: Theme.border
                    }

                    Label {
                        text: modelData.label + " (" + sectionItems.length + ")"
                        font.pixelSize: Theme.px(13)
                        font.weight: Font.DemiBold
                        color: Theme.textSecondary
                    }

                    Surface {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Theme.px(1)
                        radius: 0
                        color: Theme.border
                    }
                }

                GridLayout {
                    visible: sectionItems.length > 0
                    Layout.fillWidth: true
                    columns: listPage.width > Theme.px(560) ? 2 : 1
                    rowSpacing: Theme.px(12)
                    columnSpacing: Theme.px(12)

                    Repeater {
                        model: sectionItems

                        delegate: GoalCard {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredWidth: 1
                            goalData: modelData
                            compactTasks: true
                            onClicked: root.openEditor(modelData.id)
                        }
                    }

                    Item {
                        visible: sectionItems.length === 1 && parent.columns === 2
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                    }
                }

                Label {
                    visible: sectionItems.length === 0
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "В этой категории пока нет целей"
                    font.pixelSize: Theme.px(12)
                    color: Theme.textSecondary
                }
            }
        }

        SectionCard {
            visible: root.groupedSections.length === 0
            Layout.fillWidth: true

            Label {
                text: "Выберите хотя бы один статус в фильтре выше, чтобы отобразить цели."
                font.pixelSize: Theme.px(13)
                color: Theme.textSecondary
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }

    GoalEditor {
        id: goalEditor
        anchors.fill: parent
        goalModel: root.goalModel
        goalId: root.selectedGoalId

        opacity: root.editorOpen ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        onBackRequested: root.closeEditor()
    }
}
