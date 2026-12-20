import GoalTracker

AppPage {
    id: root
    title: "Дашборд"
    subTitle: "Сводка и динамика достижения активных целей"

    headerActions: RowLayout {
        spacing: Theme.px(8)

        But {
            text: "Тест напоминания"
            onClicked: ReminderManager.triggerTestReminder()
        }

        But {
            text: "Заполнить данными"
            onClicked: seedConfirmDialog.open()
        }
    }

    ConfirmDialog {
        id: seedConfirmDialog
        dialogTitle: "Заполнение тестовыми данными"
        message: "Все текущие цели и задачи будут удалены и заменены демонстрационным набором из 8 целей. Продолжить?"
        confirmText: "Заменить"
        onConfirmed: {
            DatabaseManager.seedDemoData();
            Theme.showToast("Демонстрационные цели успешно загружены.", "success");
        }
    }

    property var goalModel
    signal openGoalRequested(int goalId)

    property int selectedGoalFilterId: -1
    property int sortMode: 0
    property bool sortAscending: true

    property var activeGoals: []
    property var filteredGoals: []
    property var goalFilterOptions: [
        {
            id: -1,
            title: "Все активные цели"
        }
    ]

    property int avgProgress: 0
    property var nearestItem: null
    property int weekTasksTotal: 0
    property int weekTasksDone: 0

    function parseDate(str) {
        if (!str)
            return null;
        var parts = str.split(/[.\s:]/);
        if (parts.length < 3)
            return null;
        return new Date(parseInt(parts[0]), parseInt(parts[1]) - 1, parseInt(parts[2]), parts[3] ? parseInt(parts[3]) : 23, parts[4] ? parseInt(parts[4]) : 59);
    }

    function rebuildDashboard() {
        if (!root.goalModel)
            return;
        var allActive = [];
        var filterOpts = [
            {
                id: -1,
                title: "Все активные цели"
            }
        ];
        var progressSum = 0;

        var now = new Date();
        var pastLimit = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
        var weekLimit = new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000);

        var bestNearest = null;
        var weekTotal = 0;
        var weekDone = 0;

        var count = root.goalModel.rowCount();
        for (var i = 0; i < count; i++) {
            var idx = root.goalModel.index(i, 0);
            var status = root.goalModel.data(idx, GoalModel.StatusRole);
            var isArchived = root.goalModel.data(idx, GoalModel.IsArchivedRole);

            if (status !== "Активна" || isArchived)
                continue;
            var g = {
                id: root.goalModel.data(idx, GoalModel.IdRole),
                title: root.goalModel.data(idx, GoalModel.TitleRole),
                desc: root.goalModel.data(idx, GoalModel.DescRole),
                startDate: root.goalModel.data(idx, GoalModel.StartDateRole),
                deadline: root.goalModel.data(idx, GoalModel.DeadlineRole),
                status: status,
                progress: root.goalModel.data(idx, GoalModel.ProgressRole),
                tasks: root.goalModel.data(idx, GoalModel.TasksRole) || []
            };

            allActive.push(g);
            filterOpts.push({
                id: g.id,
                title: g.title
            });
            progressSum += g.progress;

            var gDate = parseDate(g.deadline);
            if (gDate && (!bestNearest || gDate < bestNearest.date)) {
                bestNearest = {
                    goalId: g.id,
                    title: g.title,
                    sub: "Цель",
                    date: gDate,
                    rawDeadline: g.deadline
                };
            }

            for (var j = 0; j < g.tasks.length; j++) {
                var t = g.tasks[j];
                var tDate = parseDate(t.deadline);
                if (!tDate)
                    continue;
                if (!t.isCompleted && (!bestNearest || tDate < bestNearest.date)) {
                    bestNearest = {
                        goalId: g.id,
                        title: t.title,
                        sub: g.title,
                        date: tDate,
                        rawDeadline: t.deadline
                    };
                }

                if (tDate >= pastLimit && tDate <= weekLimit) {
                    weekTotal++;
                    if (t.isCompleted)
                        weekDone++;
                }
            }
        }

        root.activeGoals = allActive;
        root.goalFilterOptions = filterOpts;
        root.avgProgress = allActive.length > 0 ? Math.round(progressSum / allActive.length) : 0;
        root.nearestItem = bestNearest;
        root.weekTasksTotal = weekTotal;
        root.weekTasksDone = weekDone;

        var foundSelected = false;
        for (var k = 0; k < filterOpts.length; k++) {
            if (filterOpts[k].id === root.selectedGoalFilterId) {
                foundSelected = true;
                break;
            }
        }
        if (!foundSelected)
            root.selectedGoalFilterId = -1;

        applyFiltersAndSort();
    }

    function applyFiltersAndSort() {
        var list = root.activeGoals.slice();

        if (root.selectedGoalFilterId !== -1) {
            list = list.filter(function (item) {
                return item.id === root.selectedGoalFilterId;
            });
        }

        var dir = root.sortAscending ? 1 : -1;
        list.sort(function (a, b) {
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

        root.filteredGoals = list;
    }

    Component.onCompleted: rebuildDashboard()
    onGoalModelChanged: rebuildDashboard()
    onSelectedGoalFilterIdChanged: applyFiltersAndSort()
    onSortModeChanged: applyFiltersAndSort()
    onSortAscendingChanged: applyFiltersAndSort()

    Connections {
        target: root.goalModel

        function onModelReset() {
            root.rebuildDashboard();
        }

        function onDataChanged() {
            root.rebuildDashboard();
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: parent.width > Theme.px(520) ? 2 : 1
        columnSpacing: Theme.px(12)
        rowSpacing: Theme.px(12)

        SectionCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.px(12)

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(4)

                    Label {
                        text: "Активные цели"
                        font.pixelSize: Theme.px(13)
                        color: Theme.textSecondary
                    }

                    Label {
                        text: root.activeGoals.length + " в работе"
                        font.pixelSize: Theme.px(22)
                        font.weight: Font.Bold
                    }

                    Label {
                        text: root.activeGoals.length > 0 ? "Средний прогресс: " + root.avgProgress + "%" : "Переведите цель в статус «Активна»"
                        font.pixelSize: Theme.px(12)
                        color: Theme.textSecondary
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                Surface {
                    implicitWidth: Theme.px(48)
                    implicitHeight: Theme.px(48)
                    radius: Theme.px(12)
                    color: Theme.accentSoft

                    Label {
                        anchors.centerIn: parent
                        text: root.avgProgress + "%"
                        font.pixelSize: Theme.px(14)
                        font.weight: Font.Bold
                        color: Theme.accent
                    }
                }
            }
        }

        SectionCard {
            id: nearestCard
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            clickable: root.nearestItem !== null

            onClicked: {
                if (root.nearestItem)
                    root.openGoalRequested(root.nearestItem.goalId);
            }

            readonly property int daysLeft: root.nearestItem ? Math.ceil((root.nearestItem.date - new Date()) / (1000 * 60 * 60 * 24)) : 0

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(4)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(8)

                    Label {
                        text: "Ближайший дедлайн"
                        font.pixelSize: Theme.px(13)
                        color: Theme.textSecondary
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                    }

                    Label {
                        visible: root.nearestItem !== null
                        text: nearestCard.daysLeft < 0 ? "Просрочено (" + Math.abs(nearestCard.daysLeft) + " дн.)" : (nearestCard.daysLeft === 0 ? "Сегодня" : Theme.formatRuDateTime(root.nearestItem.rawDeadline) + " (" + nearestCard.daysLeft + " дн.)")
                        font.pixelSize: Theme.px(12)
                        font.weight: Font.DemiBold
                        color: nearestCard.daysLeft < 0 ? Theme.dangerText : (nearestCard.daysLeft <= 3 ? Theme.deadlineText : Theme.completedText)
                    }
                }

                Label {
                    text: root.nearestItem ? root.nearestItem.title : "Нет ближайших сроков"
                    font.pixelSize: Theme.px(17)
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Label {
                    text: root.nearestItem ? "Цель: " + root.nearestItem.sub + "  ›" : "Все этапы выполнены или не запланированы"
                    font.pixelSize: Theme.px(12)
                    color: Theme.textSecondary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }
    }
    SectionCard {
        id: weekCard
        Layout.fillWidth: true
        readonly property real weekRatio: root.weekTasksTotal > 0 ? (root.weekTasksDone / root.weekTasksTotal) : 0.0

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(12)

            Label {
                text: "Задачи на ближайшие 7 дней"
                font.pixelSize: Theme.px(14)
                font.weight: 600
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Label {
                text: root.weekTasksTotal > 0 ? "Выполнено " + root.weekTasksDone + " из " + root.weekTasksTotal + " (" + Math.round(weekCard.weekRatio * 100) + "%)" : "На ближайшую неделю задач нет"
                font.pixelSize: Theme.px(13)
                font.weight: Font.DemiBold
                color: root.weekTasksTotal > 0 && root.weekTasksDone === root.weekTasksTotal ? Theme.completedText : Theme.textSecondary
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: Theme.px(8)
            radius: height / 2
            color: Theme.border

            Rectangle {
                width: parent.width * weekCard.weekRatio
                height: parent.height
                radius: height / 2
                color: root.weekTasksTotal > 0 && root.weekTasksDone === root.weekTasksTotal ? Theme.completed : Theme.accent

                Behavior on width {
                    NumberAnimation {
                        duration: 220
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        Layout.topMargin: Theme.px(4)
        columns: parent.width > Theme.px(700) ? 2 : 1
        columnSpacing: Theme.px(12)
        rowSpacing: Theme.px(8)

        Label {
            text: "Динамика достижения целей"
            font.pixelSize: Theme.px(16)
            font.weight: Font.Bold
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
        }

        Flow {
            Layout.fillWidth: parent.width <= Theme.px(700)
            Layout.alignment: parent.width > Theme.px(700) ? Qt.AlignRight : Qt.AlignLeft
            spacing: Theme.px(8)

            ComboBox {
                implicitWidth: Theme.px(260)
                model: root.goalFilterOptions
                textRole: "title"

                currentIndex: {
                    for (var i = 0; i < root.goalFilterOptions.length; i++) {
                        if (root.goalFilterOptions[i].id === root.selectedGoalFilterId)
                            return i;
                    }
                    return 0;
                }

                onActivated: function (idx) {
                    root.selectedGoalFilterId = root.goalFilterOptions[idx].id;
                }
            }

            ComboBox {
                implicitWidth: Theme.px(145)
                model: ["По сроку", "По прогрессу", "По названию"]
                currentIndex: root.sortMode

                onActivated: function (idx) {
                    root.sortMode = idx;
                }
            }

            But {
                implicitWidth: Theme.px(82)
                implicitHeight: Theme.px(38)
                text: root.sortAscending ? "↑ ASC" : "↓ DESC"
                onClicked: root.sortAscending = !root.sortAscending
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: (root.selectedGoalFilterId !== -1 || parent.width <= Theme.px(560)) ? 1 : 2
        rowSpacing: Theme.px(12)
        columnSpacing: Theme.px(12)

        Repeater {
            model: root.filteredGoals

            delegate: GoalCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                goalData: modelData
                compactTasks: root.selectedGoalFilterId === -1
                onClicked: root.openGoalRequested(modelData.id)
            }
        }
    }

    SectionCard {
        visible: root.filteredGoals.length === 0
        Layout.fillWidth: true

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.px(6)

            Label {
                text: "Нет активных целей для отображения"
                font.pixelSize: Theme.px(14)
                font.weight: 600
            }

            Label {
                text: "В статистике отображаются только цели со статусом «Активна». Выберите цель на вкладке «Цели» и переведите её в статус «Активна»."
                font.pixelSize: Theme.px(12)
                color: Theme.textSecondary
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
}
