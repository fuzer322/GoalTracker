import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import GoalTracker

AppPage {
    id: root

    property var goalModel
    property int goalId: -1

    property var currentGoal: null
    property bool editMode: false
    property string draftTitle: ""
    property string draftDesc: ""
    property var draftTasks: []
    property int tempIdCounter: -1
    property int editingTaskIndex: -1
    property bool creatingTask: false
    property int insertAfterIndex: -1
    property string taskDraftTitle: ""
    property string taskDraftDesc: ""
    property real taskDraftTimestamp: 0
    property real taskMinTimestamp: 0
    property real taskMaxTimestamp: 0
    property int highlightedTaskId: -1

    readonly property bool isNewGoal: root.goalId === -1
    readonly property bool isTaskBusy: root.editingTaskIndex !== -1 || root.creatingTask
    readonly property var taskList: root.editMode ? root.draftTasks : (root.currentGoal ? (root.currentGoal.tasks || []) : [])

    readonly property int lastCompletedIndex: {
        var idx = -1;
        for (var i = 0; i < taskList.length; i++) {
            if (taskList[i].isCompleted)
                idx = i;
        }
        return idx;
    }

    readonly property int firstActiveIndex: {
        for (var i = 0; i < taskList.length; i++) {
            if (!taskList[i].isCompleted)
                return i;
        }
        return -1;
    }

    readonly property var effectiveStartDate: {
        if (!root.editMode)
            return Theme.parseDate(root.currentGoal ? root.currentGoal.startDate : "");
        if (goalStartField.text.trim() === "")
            return new Date();
        return goalStartField.parsedDate;
    }

    readonly property string goalValidationError: {
        if (!root.editMode)
            return "";
        if (root.draftTitle.trim().length === 0)
            return "Введите название цели";
        if (!goalStartField.isValid)
            return "Некорректная дата старта цели (ДД.ММ.ГГГГ ЧЧ:ММ или оставьте пустым)";
        if (!goalDeadlineField.isValid)
            return "Укажите корректный срок выполнения цели (ДД.ММ.ГГГГ ЧЧ:ММ)";

        var startDt = root.effectiveStartDate;
        var endDt = goalDeadlineField.parsedDate;

        if (startDt && endDt && startDt.getTime() >= endDt.getTime())
            return "Дата старта цели должна быть строго раньше дедлайна цели";

        if (root.taskList.length > 0) {
            var firstTaskDt = Theme.parseDate(root.taskList[0].deadline);
            if (startDt && firstTaskDt && startDt.getTime() >= firstTaskDt.getTime())
                return "Старт цели должен быть строго раньше первой задачи (" + Theme.formatDate(root.taskList[0].deadline) + ")";

            var lastTaskDt = Theme.parseDate(root.taskList[root.taskList.length - 1].deadline);
            if (endDt && lastTaskDt && endDt.getTime() <= lastTaskDt.getTime())
                return "Дедлайн цели должен быть строго позже последней задачи (" + Theme.formatDate(root.taskList[root.taskList.length - 1].deadline) + ")";
        }
        return "";
    }

    readonly property var dayTicksModel: {
        var minMs = root.taskMinTimestamp;
        var maxMs = root.taskMaxTimestamp;
        var span = maxMs - minMs;
        if (span <= 0)
            return [];

        var dayMs = 24 * 3600 * 1000;
        var totalDays = Math.ceil(span / dayMs);
        if (totalDays > 45)
            return [];

        var majorStepDays = totalDays <= 8 ? 1 : (totalDays <= 16 ? 2 : 5);
        var minorStepMs = totalDays <= 8 ? (12 * 3600 * 1000) : dayMs;

        var startDt = new Date(minMs);
        var baseMidnight = new Date(startDt.getFullYear(), startDt.getMonth(), startDt.getDate(), 0, 0, 0, 0).getTime();

        var ticks = [];
        for (var t = baseMidnight + minorStepMs; t < maxMs; t += minorStepMs) {
            if (t <= minMs)
                continue;
            var ratio = (t - minMs) / span;
            if (ratio < 0.04 || ratio > 0.96)
                continue;

            var d = new Date(t);
            var isMidnight = (d.getHours() === 0 && d.getMinutes() === 0);
            var daysFromStart = Math.round((t - baseMidnight) / dayMs);
            var isMajor = isMidnight && (daysFromStart % majorStepDays === 0);

            if (isMajor && (ratio < 0.06 || ratio > 0.94))
                isMajor = false;

            var dd = String(d.getDate()).padStart(2, "0");
            var mm = String(d.getMonth() + 1).padStart(2, "0");
            ticks.push({
                ratio: ratio,
                major: isMajor,
                label: isMajor ? (dd + "." + mm) : ""
            });
        }
        return ticks;
    }

    signal backRequested
    signal goalCreated(int newGoalId)

    contentLocked: root.isTaskBusy
    title: root.isNewGoal ? "Новая цель" : (root.editMode ? "Редактирование цели" : (root.currentGoal ? root.currentGoal.title : "Цель"))
    subTitle: {
        if (!root.currentGoal)
            return "";
        if (root.editMode)
            return "Настройте параметры цели и этапы — статус пересчитается автоматически";
        var statusStr = root.currentGoal.isArchived ? "В архиве (" + root.currentGoal.status + ")" : root.currentGoal.status;
        return "Статус: " + statusStr + "  •  Срок: " + Theme.formatDate(root.currentGoal.deadline);
    }

    function cloneTasks(srcList) {
        var res = [];
        var arr = srcList || [];
        for (var i = 0; i < arr.length; i++) {
            res.push({
                id: arr[i].id,
                goalId: arr[i].goalId,
                title: arr[i].title || "",
                desc: arr[i].desc || "",
                deadline: arr[i].deadline || "",
                isCompleted: Boolean(arr[i].isCompleted),
                notified: Boolean(arr[i].notified)
            });
        }
        return res;
    }

    function sortDraftTasks() {
        var copy = root.draftTasks.slice();
        copy.sort(function (a, b) {
            var da = Theme.parseDate(a.deadline);
            var db = Theme.parseDate(b.deadline);
            return (da ? da.getTime() : 0) - (db ? db.getTime() : 0);
        });
        root.draftTasks = copy;
    }

    function loadGoalFromModel() {
        if (!root.goalModel || root.goalId === -1) {
            if (!root.editMode)
                root.currentGoal = null;
            return;
        }
        var count = root.goalModel.rowCount();
        for (var i = 0; i < count; i++) {
            var idx = root.goalModel.index(i, 0);
            if (root.goalModel.data(idx, GoalModel.IdRole) === root.goalId) {
                root.currentGoal = {
                    id: root.goalModel.data(idx, GoalModel.IdRole),
                    title: root.goalModel.data(idx, GoalModel.TitleRole),
                    desc: root.goalModel.data(idx, GoalModel.DescRole),
                    startDate: root.goalModel.data(idx, GoalModel.StartDateRole),
                    deadline: root.goalModel.data(idx, GoalModel.DeadlineRole),
                    status: root.goalModel.data(idx, GoalModel.StatusRole),
                    isArchived: Boolean(root.goalModel.data(idx, GoalModel.IsArchivedRole)),
                    progress: root.goalModel.data(idx, GoalModel.ProgressRole),
                    tasks: root.goalModel.data(idx, GoalModel.TasksRole) || []
                };
                return;
            }
        }
        if (!root.editMode && (!root.currentGoal || root.currentGoal.id !== root.goalId))
            root.currentGoal = null;
    }

    function startNewGoal() {
        root.cancelTaskEdit();
        var now = new Date();
        var nextWeek = new Date(now.getTime() + 7 * 24 * 3600 * 1000);
        var defaultStart = Theme.formatDate(now, true);
        var defaultEnd = Theme.formatDate(nextWeek, true);

        root.currentGoal = {
            id: -1,
            title: "Новая цель",
            desc: "",
            startDate: defaultStart,
            deadline: defaultEnd,
            status: "Создана",
            isArchived: false,
            progress: 0,
            tasks: []
        };
        root.draftTitle = "Новая цель";
        root.draftDesc = "";
        root.draftTasks = [];
        root.tempIdCounter = -1;
        goalStartField.text = Theme.formatDate(defaultStart);
        goalDeadlineField.text = Theme.formatDate(defaultEnd);
        root.editMode = true;
    }

    function enterEditMode() {
        if (!root.currentGoal)
            root.loadGoalFromModel();
        if (!root.currentGoal)
            return;

        root.cancelTaskEdit();
        root.draftTitle = root.currentGoal.title || "";
        root.draftDesc = root.currentGoal.desc || "";
        root.draftTasks = cloneTasks(root.currentGoal.tasks);
        root.tempIdCounter = -1;
        goalStartField.text = Theme.formatDate(root.currentGoal.startDate);
        goalDeadlineField.text = Theme.formatDate(root.currentGoal.deadline);
        root.editMode = true;
    }

    function cancelEditMode() {
        root.cancelTaskEdit();
        if (root.isNewGoal) {
            root.editMode = false;
            root.currentGoal = null;
            root.backRequested();
            return;
        }
        root.editMode = false;
        root.draftTasks = [];
        root.loadGoalFromModel();
    }

    function navigateToTask(targetTaskId, openEdit) {
        root.loadGoalFromModel();
        if (openEdit) {
            root.enterEditMode();
            for (var i = 0; i < root.draftTasks.length; i++) {
                if (root.draftTasks[i].id === targetTaskId) {
                    root.startEditTask(i);
                    break;
                }
            }
        }
        Qt.callLater(function () {
            for (var j = 0; j < root.taskList.length; j++) {
                if (root.taskList[j].id === targetTaskId) {
                    var rowItem = taskRepeater.itemAt(j);
                    if (rowItem) {
                        root.scrollToItem(rowItem);
                        if (!openEdit) {
                            root.highlightedTaskId = targetTaskId;
                            highlightResetTimer.restart();
                        }
                    }
                    break;
                }
            }
        });
    }

    function openTaskForEditById(targetTaskId) {
        root.navigateToTask(targetTaskId, true);
    }

    function saveGoalChanges() {
        if (!root.editMode || !root.currentGoal)
            return;
        if (root.isTaskBusy) {
            Theme.showToast("Сначала завершите или отмените редактирование текущего этапа.", "warning");
            return;
        }
        if (root.goalValidationError !== "") {
            Theme.showToast(root.goalValidationError, "warning");
            return;
        }

        var startToSave = goalStartField.text.trim() === "" ? Theme.formatDate(new Date(), true) : Theme.formatDate(goalStartField.parsedDate, true);
        var deadlineToSave = Theme.formatDate(goalDeadlineField.parsedDate, true);
        var titleToSave = root.draftTitle.trim();
        var descToSave = root.draftDesc.trim();

        if (root.isNewGoal) {
            var createdId = DatabaseManager.addGoal(titleToSave, descToSave, deadlineToSave, startToSave);
            if (createdId === -1)
                return;
            var savedTasks = [];
            for (var i = 0; i < root.draftTasks.length; i++) {
                var t = root.draftTasks[i];
                var newTaskId = DatabaseManager.addTask(createdId, t.title, t.desc, t.deadline);
                if (newTaskId === -1)
                    continue;
                savedTasks.push({
                    id: newTaskId,
                    goalId: createdId,
                    title: t.title,
                    desc: t.desc,
                    deadline: t.deadline,
                    isCompleted: false,
                    notified: false
                });
            }
            root.currentGoal = {
                id: createdId,
                title: titleToSave,
                desc: descToSave,
                startDate: startToSave,
                deadline: deadlineToSave,
                status: savedTasks.length > 0 ? "Активна" : "Создана",
                isArchived: false,
                progress: 0,
                tasks: savedTasks
            };
            root.editMode = false;
            root.draftTasks = [];
            root.goalCreated(createdId);
            Theme.showToast("Новая цель успешно создана.", "success");
        } else {
            var ok = DatabaseManager.saveGoalWithTasks(root.currentGoal.id, titleToSave, descToSave, deadlineToSave, root.currentGoal.status, startToSave, root.draftTasks);
            if (!ok)
                return;
            root.editMode = false;
            root.draftTasks = [];
            root.loadGoalFromModel();
            Theme.showToast("Изменения цели сохранены.", "success");
        }
    }

    function cancelTaskEdit() {
        root.editingTaskIndex = -1;
        root.creatingTask = false;
        root.insertAfterIndex = -1;
        root.taskDraftTitle = "";
        root.taskDraftDesc = "";
    }

    function computeSlotBounds(leftMs, rightMs) {
        var stepMs = 5 * 60 * 1000;
        var minT = (Math.floor(leftMs / stepMs) + 1) * stepMs;
        var maxT = (Math.ceil(rightMs / stepMs) - 1) * stepMs;
        if (minT > maxT)
            return null;
        return {
            min: minT,
            max: maxT
        };
    }

    function getGoalBoundaryMs() {
        var startDt = root.editMode ? root.effectiveStartDate : Theme.parseDate(root.currentGoal ? root.currentGoal.startDate : "");
        var endDt = (root.editMode && goalDeadlineField.parsedDate) ? goalDeadlineField.parsedDate : Theme.parseDate(root.currentGoal ? root.currentGoal.deadline : "");
        return {
            startMs: startDt ? startDt.getTime() : Date.now(),
            endMs: endDt ? endDt.getTime() : (Date.now() + 86400000)
        };
    }

    function startCreateTask(afterIndex) {
        if (root.isTaskBusy || !root.currentGoal)
            return;
        var goalBounds = getGoalBoundaryMs();
        var leftMs = afterIndex >= 0 ? Theme.parseDate(root.draftTasks[afterIndex].deadline).getTime() : goalBounds.startMs;
        var rightMs = (afterIndex + 1 < root.draftTasks.length) ? Theme.parseDate(root.draftTasks[afterIndex + 1].deadline).getTime() : goalBounds.endMs;
        var bounds = computeSlotBounds(leftMs, rightMs);
        if (!bounds) {
            Theme.showToast("Недостаточно времени между границами для вставки этапа (нужен интервал больше 5 минут).", "warning");
            return;
        }
        root.insertAfterIndex = afterIndex;
        root.taskMinTimestamp = bounds.min;
        root.taskMaxTimestamp = bounds.max;
        var stepMs = 5 * 60 * 1000;
        var mid = Math.round(((bounds.min + bounds.max) / 2) / stepMs) * stepMs;
        root.taskDraftTimestamp = Math.max(bounds.min, Math.min(bounds.max, mid));
        root.taskDraftTitle = "";
        root.taskDraftDesc = "";
        root.creatingTask = true;
    }

    function startEditTask(taskIndex) {
        if (root.isTaskBusy || !root.currentGoal)
            return;
        var task = root.draftTasks[taskIndex];
        var goalBounds = getGoalBoundaryMs();
        var leftMs = taskIndex > 0 ? Theme.parseDate(root.draftTasks[taskIndex - 1].deadline).getTime() : goalBounds.startMs;
        var rightMs = (taskIndex + 1 < root.draftTasks.length) ? Theme.parseDate(root.draftTasks[taskIndex + 1].deadline).getTime() : goalBounds.endMs;
        var curMs = Theme.parseDate(task.deadline).getTime();
        var bounds = computeSlotBounds(leftMs, rightMs);
        if (!bounds) {
            Theme.showToast("Текущий срок этапа упёрся в границы — сдвиг на слайдере ограничен.", "warning");
            bounds = {
                min: curMs,
                max: curMs
            };
        }
        root.editingTaskIndex = taskIndex;
        root.taskMinTimestamp = bounds.min;
        root.taskMaxTimestamp = bounds.max;
        root.taskDraftTimestamp = Math.max(bounds.min, Math.min(bounds.max, curMs));
        root.taskDraftTitle = task.title || "";
        root.taskDraftDesc = task.desc || "";
    }

    function saveTaskDraft() {
        if (root.taskDraftTitle.trim().length === 0)
            return;
        if (root.taskDraftTimestamp < root.taskMinTimestamp || root.taskDraftTimestamp > root.taskMaxTimestamp) {
            Theme.showToast("Срок этапа выходит за допустимые границы.", "warning");
            return;
        }
        var deadlineDb = Theme.formatDate(new Date(root.taskDraftTimestamp), true);
        var updated = root.draftTasks.slice();
        if (root.creatingTask) {
            updated.push({
                id: root.tempIdCounter--,
                goalId: root.goalId,
                title: root.taskDraftTitle.trim(),
                desc: root.taskDraftDesc.trim(),
                deadline: deadlineDb,
                isCompleted: false,
                notified: false
            });
        } else if (root.editingTaskIndex >= 0 && root.editingTaskIndex < updated.length) {
            var old = updated[root.editingTaskIndex];
            updated[root.editingTaskIndex] = {
                id: old.id,
                goalId: old.goalId,
                title: root.taskDraftTitle.trim(),
                desc: root.taskDraftDesc.trim(),
                deadline: deadlineDb,
                isCompleted: old.isCompleted,
                notified: old.deadline !== deadlineDb ? false : old.notified
            };
        }
        root.draftTasks = updated;
        root.sortDraftTasks();
        root.cancelTaskEdit();
    }

    function duplicateDraftTask(taskIndex) {
        if (taskIndex < 0 || taskIndex >= root.draftTasks.length)
            return;
        var src = root.draftTasks[taskIndex];
        var goalBounds = getGoalBoundaryMs();
        var leftMs = Theme.parseDate(src.deadline).getTime();
        var rightMs = (taskIndex + 1 < root.draftTasks.length) ? Theme.parseDate(root.draftTasks[taskIndex + 1].deadline).getTime() : goalBounds.endMs;
        var bounds = computeSlotBounds(leftMs, rightMs);
        if (!bounds) {
            Theme.showToast("Недостаточно времени после этапа для создания копии.", "warning");
            return;
        }
        var stepMs = 5 * 60 * 1000;
        var mid = Math.round(((bounds.min + bounds.max) / 2) / stepMs) * stepMs;
        var targetMs = Math.max(bounds.min, Math.min(bounds.max, mid));
        var updated = root.draftTasks.slice();
        updated.push({
            id: root.tempIdCounter--,
            goalId: root.goalId,
            title: src.title + " (Копия)",
            desc: src.desc,
            deadline: Theme.formatDate(new Date(targetMs), true),
            isCompleted: false,
            notified: false
        });
        root.draftTasks = updated;
        root.sortDraftTasks();
    }

    function removeDraftTask(taskIndex) {
        if (taskIndex < 0 || taskIndex >= root.draftTasks.length)
            return;
        var updated = root.draftTasks.slice();
        updated.splice(taskIndex, 1);
        root.draftTasks = updated;
    }

    onGoalIdChanged: {
        if (root.goalId !== -1) {
            root.editMode = false;
            root.cancelTaskEdit();
            root.loadGoalFromModel();
        }
    }

    onGoalModelChanged: root.loadGoalFromModel()

    Connections {
        target: root.goalModel
        function onModelReset() {
            if (!root.editMode)
                root.loadGoalFromModel();
        }
        function onDataChanged() {
            if (!root.editMode)
                root.loadGoalFromModel();
        }
    }

    Connections {
        target: DatabaseManager
        function onGoalsChanged() {
            if (!root.editMode)
                root.loadGoalFromModel();
        }
        function onTasksChanged(changedGoalId) {
            if (!root.editMode && changedGoalId === root.goalId)
                root.loadGoalFromModel();
        }
        function onOperationFailed(message) {
            Theme.showToast(message, "warning");
        }
    }

    headerActions: RowLayout {
        spacing: Theme.px(8)

        But {
            visible: !root.editMode
            implicitWidth: backRow.implicitWidth + leftPadding + rightPadding

            RowLayout {
                id: backRow

                anchors.centerIn: parent
                spacing: Theme.px(6)

                AppIcon {
                    source: "qrc:/GoalTracker/svg/chevron-down.svg"
                    size: Theme.px(14)
                    rotation: 90
                    color: Theme.fontColor
                }

                Label {
                    text: "Назад"
                    font.pixelSize: Theme.px(14)
                    font.weight: 500
                    color: Theme.fontColor
                }
            }

            onClicked: root.backRequested()
        }

        But {
            id: moreBtn
            visible: !root.editMode
            implicitWidth: Theme.px(42)
            text: "⋯"
            onClicked: actionsMenu.open()

            ActionMenu {
                id: actionsMenu
                x: parent.width - width
                width: Theme.px(210)
                anchorHeight: moreBtn.height
                items: {
                    var isCancelled = root.currentGoal && root.currentGoal.status === "Отменена";
                    var isArchived = root.currentGoal && root.currentGoal.isArchived;
                    return [
                        {
                            label: "Редактировать",
                            action: "edit",
                            icon: "qrc:/GoalTracker/svg/edit.svg"
                        },
                        {
                            label: "Копировать цель",
                            action: "copy",
                            icon: "qrc:/GoalTracker/svg/copy.svg"
                        },
                        {
                            label: isArchived ? "Вернуть из архива" : "В архив",
                            action: "archive",
                            icon: "qrc:/GoalTracker/svg/archive.svg"
                        },
                        {
                            label: isCancelled ? "Возобновить цель" : "Отменить цель",
                            action: "cancelToggle",
                            icon: "qrc:/GoalTracker/svg/warn.svg"
                        },
                        {
                            label: "Удалить цель",
                            action: "delete",
                            icon: "qrc:/GoalTracker/svg/delete.svg",
                            danger: true
                        }
                    ];
                }
                onTriggered: function (itemData) {
                    if (!root.currentGoal)
                        return;
                    if (itemData.action === "edit") {
                        root.enterEditMode();
                    } else if (itemData.action === "copy") {
                        var newId = root.goalModel.duplicateGoal(root.currentGoal.id);
                        if (newId !== -1)
                            Theme.showToast("Создана копия цели в общем списке.", "info");
                    } else if (itemData.action === "archive") {
                        var wasArchived = root.currentGoal.isArchived;
                        root.goalModel.toggleArchive(root.currentGoal.id, !wasArchived);
                        Theme.showToast(wasArchived ? "Цель возвращена из архива." : "Цель перенесена в архив.", "info");
                    } else if (itemData.action === "cancelToggle") {
                        var nextStatus = "Отменена";
                        if (root.currentGoal.status === "Отменена") {
                            var tasks = root.taskList;
                            if (tasks.length === 0) {
                                nextStatus = "Создана";
                            } else {
                                var allDone = tasks.every(function (t) {
                                    return Boolean(t.isCompleted);
                                });
                                nextStatus = allDone ? "Завершена" : "Активна";
                            }
                        }
                        root.goalModel.editGoal(root.currentGoal.id, root.currentGoal.title, root.currentGoal.desc, root.currentGoal.deadline, nextStatus, root.currentGoal.startDate);
                        Theme.showToast(nextStatus === "Отменена" ? "Цель отменена." : "Цель возобновлена.", "info");
                    } else if (itemData.action === "delete") {
                        deleteGoalDialog.open();
                    }
                }
            }
        }

        But {
            visible: root.editMode
            enabled: !root.isTaskBusy
            text: "Отмена"
            onClicked: root.cancelEditMode()
        }

        But {
            visible: root.editMode
            enabled: !root.isTaskBusy
            primary: true
            text: "Сохранить"
            onClicked: root.saveGoalChanges()
        }
    }

    overlayContent: Loader {
        active: root.isTaskBusy
        visible: active
        anchors.centerIn: parent
        width: Math.min(parent.width - Theme.px(40), Theme.px(540))
        sourceComponent: taskFormComponent
    }

    Timer {
        id: highlightResetTimer
        interval: 1800
        onTriggered: root.highlightedTaskId = -1
    }

    ConfirmDialog {
        id: deleteGoalDialog
        dialogTitle: "Удаление цели"
        message: "Вы действительно хотите удалить цель «" + (root.currentGoal ? root.currentGoal.title : "") + "» и все её задачи? Это действие необратимо."
        confirmText: "Удалить"
        onConfirmed: {
            if (root.currentGoal) {
                let idToRemove = root.currentGoal.id;
                root.backRequested();
                root.goalModel.removeGoal(idToRemove);
                Theme.showToast("Цель удалена.", "info");
            }
        }
    }

    SectionCard {
        visible: root.currentGoal !== null
        Layout.fillWidth: true
        title: root.editMode ? "Основные параметры цели" : "Описание и прогресс"

        ColumnLayout {
            visible: !root.editMode
            Layout.fillWidth: true
            spacing: Theme.px(12)

            Label {
                text: (root.currentGoal && root.currentGoal.desc !== "") ? root.currentGoal.desc : "Описание не добавлено."
                font.pixelSize: Theme.px(13)
                color: (root.currentGoal && root.currentGoal.desc !== "") ? Theme.fontColor : Theme.textSecondary
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            ProgressBar {
                goalStartDate: root.currentGoal ? root.currentGoal.startDate : ""
                goalDeadline: root.currentGoal ? root.currentGoal.deadline : ""
                tasks: root.taskList
                Layout.fillWidth: true
            }
        }

        ColumnLayout {
            visible: root.editMode
            Layout.fillWidth: true
            spacing: Theme.px(12)

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(4)

                Label {
                    text: "Название цели *"
                    font.pixelSize: Theme.px(12)
                    font.weight: 600
                    color: Theme.textSecondary
                }

                TextField {
                    Layout.fillWidth: true
                    font.pixelSize: Theme.px(15)
                    font.weight: 600
                    placeholderText: "Например: Выучить английский до уровня B1"
                    text: root.draftTitle
                    onTextEdited: root.draftTitle = text
                    background: Surface {
                        radius: Theme.px(8)
                        color: Theme.elevated
                        border.width: Theme.px(2)
                        border.color: root.draftTitle.trim().length === 0 ? Theme.danger : (parent.activeFocus ? Theme.accent : (parent.hovered ? Theme.textSecondary : Theme.border))
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: parent.width > Theme.px(520) ? 2 : 1
                columnSpacing: Theme.px(12)
                rowSpacing: Theme.px(12)

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.px(4)

                    Label {
                        text: "Старт (необяз. = сейчас)"
                        font.pixelSize: Theme.px(12)
                        font.weight: 600
                        color: Theme.textSecondary
                    }

                    DateTimeField {
                        id: goalStartField
                        Layout.fillWidth: true
                        allowEmpty: true
                        hasError: root.goalValidationError.indexOf("Старт") !== -1 || root.goalValidationError.indexOf("старта") !== -1
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.px(4)

                    Label {
                        text: "Срок выполнения *"
                        font.pixelSize: Theme.px(12)
                        font.weight: 600
                        color: Theme.textSecondary
                    }

                    DateTimeField {
                        id: goalDeadlineField
                        Layout.fillWidth: true
                        allowEmpty: false
                        hasError: root.goalValidationError.indexOf("Дедлайн") !== -1 || root.goalValidationError.indexOf("срок") !== -1
                    }
                }
            }

            Label {
                visible: root.goalValidationError !== ""
                text: root.goalValidationError
                font.pixelSize: Theme.px(12)
                color: Theme.dangerText
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(4)

                Label {
                    text: "Описание"
                    font.pixelSize: Theme.px(12)
                    font.weight: 600
                    color: Theme.textSecondary
                }

                TextArea {
                    Layout.fillWidth: true
                    implicitHeight: Theme.px(96)
                    placeholderText: "Подробное описание цели..."
                    text: root.draftDesc
                    onTextChanged: {
                        if (root.editMode && text !== root.draftDesc)
                            root.draftDesc = text;
                    }
                }
            }
        }
    }

    SectionCard {
        id: timelineSection
        visible: root.currentGoal !== null
        Layout.fillWidth: true
        title: "Дорожная карта этапов (" + root.taskList.length + ")"
        subTitle: root.editMode ? "Нажмите «+» на шкале для вставки этапа между границами или кликните по задаче для правки" : "Нажмите на актуальный этап, чтобы отметить выполнение, или на последний выполненный, чтобы отменить"

        Item {
            id: timelineContainer
            property real axisX: Theme.px(22)

            Layout.fillWidth: true
            implicitHeight: timelineColumn.implicitHeight

            Rectangle {
                id: axisTrack
                x: timelineContainer.axisX - width / 2
                y: Theme.px(14)
                width: Theme.px(3)
                height: Math.max(0, timelineContainer.height - Theme.px(28))
                radius: width / 2
                color: Theme.border

                Rectangle {
                    width: parent.width
                    radius: width / 2
                    color: Theme.completed
                    height: {
                        var total = root.taskList.length;
                        if (total === 0 || root.lastCompletedIndex < 0)
                            return 0;
                        if (root.lastCompletedIndex === total - 1)
                            return parent.height;
                        var item = taskRepeater.itemAt(root.lastCompletedIndex);
                        if (!item)
                            return 0;
                        return Math.max(0, Math.min(parent.height, item.y + item.cardHeight * 0.5 - Theme.px(14)));
                    }

                    Behavior on height {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }

            ColumnLayout {
                id: timelineColumn
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: Theme.px(10)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(12)

                    Item {
                        Layout.preferredWidth: Theme.px(44)
                        implicitHeight: Theme.px(26)

                        Rectangle {
                            anchors.centerIn: parent
                            width: Theme.px(12)
                            height: Theme.px(12)
                            radius: width / 2
                            color: root.lastCompletedIndex >= 0 ? Theme.completed : Theme.accent
                            border.width: Theme.px(2)
                            border.color: Theme.surface
                        }
                    }

                    Label {
                        text: "Старт: " + (root.editMode ? (goalStartField.text.trim() === "" ? "Сейчас" : goalStartField.text) : (root.currentGoal ? Theme.formatDate(root.currentGoal.startDate) : ""))
                        font.pixelSize: Theme.px(12)
                        font.weight: Font.DemiBold
                        color: Theme.textSecondary
                        Layout.fillWidth: true
                    }
                }

                Loader {
                    active: root.editMode && root.lastCompletedIndex === -1
                    visible: active
                    Layout.fillWidth: true
                    sourceComponent: plusSlotComponent
                    onLoaded: item.afterIdx = -1
                }

                Repeater {
                    id: taskRepeater
                    model: root.taskList

                    delegate: ColumnLayout {
                        id: taskRowWrapper
                        property int taskIndex: index
                        property var taskObj: modelData

                        readonly property bool isDone: Boolean(taskObj.isCompleted)
                        readonly property bool isCurrent: !isDone && (taskIndex === root.firstActiveIndex)
                        readonly property bool isLastDone: isDone && (taskIndex === root.lastCompletedIndex)
                        readonly property bool isThisTaskEditing: root.editingTaskIndex === taskIndex
                        readonly property real cardHeight: taskCardRow.height

                        Layout.fillWidth: true
                        spacing: Theme.px(10)

                        RowLayout {
                            id: taskCardRow
                            Layout.fillWidth: true
                            spacing: 0

                            Item {
                                Layout.preferredWidth: Theme.px(44)
                                Layout.fillHeight: true

                                Rectangle {
                                    x: timelineContainer.axisX
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - timelineContainer.axisX
                                    height: Theme.px(2)
                                    color: taskRowWrapper.isDone ? Theme.completed : (taskRowWrapper.isCurrent ? Theme.accent : Theme.border)
                                }

                                Rectangle {
                                    id: pulseRing
                                    visible: taskRowWrapper.isCurrent && !root.editMode
                                    x: timelineContainer.axisX - width / 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Theme.px(16)
                                    height: width
                                    radius: width / 2
                                    color: "transparent"
                                    border.width: Theme.px(2)
                                    border.color: Theme.accent

                                    ParallelAnimation {
                                        running: pulseRing.visible
                                        loops: Animation.Infinite

                                        NumberAnimation {
                                            target: pulseRing
                                            property: "scale"
                                            from: 1.0
                                            to: 1.85
                                            duration: 1600
                                            easing.type: Easing.OutCubic
                                        }

                                        NumberAnimation {
                                            target: pulseRing
                                            property: "opacity"
                                            from: 0.65
                                            to: 0.0
                                            duration: 1600
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }

                                Rectangle {
                                    x: timelineContainer.axisX - width / 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: taskRowWrapper.isCurrent ? Theme.px(16) : Theme.px(13)
                                    height: width
                                    radius: width / 2
                                    color: taskRowWrapper.isDone ? Theme.completed : (taskRowWrapper.isCurrent ? Theme.accent : Theme.surface)
                                    border.width: Theme.px(2)
                                    border.color: taskRowWrapper.isDone ? Theme.completed : (taskRowWrapper.isCurrent ? Theme.surface : Theme.textSecondary)
                                }
                            }

                            SectionCard {
                                property bool isHighlighted: root.highlightedTaskId === taskRowWrapper.taskObj.id

                                Layout.fillWidth: true
                                clickable: !root.isTaskBusy
                                border.width: isHighlighted ? Theme.px(2) : Theme.px(1)
                                border.color: (taskRowWrapper.isThisTaskEditing || taskRowWrapper.isCurrent || isHighlighted) ? Theme.accent : Theme.border

                                onClicked: {
                                    if (root.editMode) {
                                        if (!root.isTaskBusy)
                                            root.startEditTask(taskRowWrapper.taskIndex);
                                        return;
                                    }
                                    if (taskRowWrapper.isCurrent) {
                                        DatabaseManager.setTaskCompleted(taskRowWrapper.taskObj.id, true);
                                    } else if (taskRowWrapper.isLastDone) {
                                        DatabaseManager.setTaskCompleted(taskRowWrapper.taskObj.id, false);
                                    } else if (taskRowWrapper.isDone) {
                                        Theme.showToast("Сначала снимите отметку с последнего выполненного этапа.", "warning");
                                    } else {
                                        Theme.showToast("Нельзя выполнить этот этап раньше предыдущего.", "warning");
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.px(6)

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: Theme.px(8)

                                        Surface {
                                            implicitWidth: Theme.px(22)
                                            implicitHeight: Theme.px(22)
                                            radius: Theme.px(6)
                                            color: taskRowWrapper.isDone ? Theme.completed : Theme.surface
                                            border.width: Theme.px(2)
                                            border.color: taskRowWrapper.isDone ? Theme.completed : (taskRowWrapper.isCurrent ? Theme.accent : Theme.border)

                                            AppIcon {
                                                anchors.centerIn: parent
                                                visible: taskRowWrapper.isDone
                                                source: "qrc:/GoalTracker/svg/check.svg"
                                                size: Theme.px(13)
                                                color: Theme.accentText
                                            }
                                        }

                                        Label {
                                            text: (taskRowWrapper.taskIndex + 1) + ". " + taskRowWrapper.taskObj.title
                                            font.pixelSize: Theme.px(14)
                                            font.weight: taskRowWrapper.isCurrent ? Font.Bold : 600
                                            font.strikeout: taskRowWrapper.isDone
                                            color: taskRowWrapper.isDone ? Theme.textSecondary : Theme.fontColor
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }

                                        Label {
                                            text: Theme.formatDate(taskRowWrapper.taskObj.deadline)
                                            font.pixelSize: Theme.px(12)
                                            font.weight: taskRowWrapper.isCurrent ? Font.DemiBold : Font.Normal
                                            color: taskRowWrapper.isDone ? Theme.textSecondary : (taskRowWrapper.isCurrent ? Theme.accent : Theme.textSecondary)
                                        }
                                    }

                                    Label {
                                        visible: (taskRowWrapper.taskObj.desc || "") !== ""
                                        text: taskRowWrapper.taskObj.desc
                                        font.pixelSize: Theme.px(12)
                                        font.strikeout: taskRowWrapper.isDone
                                        color: Theme.textSecondary
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                }
                            }
                        }

                        Loader {
                            active: root.editMode && taskRowWrapper.taskIndex >= root.lastCompletedIndex
                            visible: active
                            Layout.fillWidth: true
                            sourceComponent: plusSlotComponent
                            onLoaded: item.afterIdx = taskRowWrapper.taskIndex
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(12)

                    Item {
                        Layout.preferredWidth: Theme.px(44)
                        implicitHeight: Theme.px(26)

                        Rectangle {
                            anchors.centerIn: parent
                            width: Theme.px(12)
                            height: Theme.px(12)
                            radius: width / 2
                            color: (root.taskList.length > 0 && root.lastCompletedIndex === root.taskList.length - 1) ? Theme.completed : Theme.border
                            border.width: Theme.px(2)
                            border.color: Theme.surface
                        }
                    }

                    Label {
                        text: "Финиш (дедлайн цели): " + (root.editMode ? goalDeadlineField.text : (root.currentGoal ? Theme.formatDate(root.currentGoal.deadline) : ""))
                        font.pixelSize: Theme.px(12)
                        font.weight: Font.DemiBold
                        color: Theme.textSecondary
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }

    Component {
        id: plusSlotComponent

        RowLayout {
            id: plusSlot
            property int afterIdx: -1

            Layout.fillWidth: true
            spacing: Theme.px(12)

            Item {
                Layout.preferredWidth: Theme.px(44)
                implicitHeight: Theme.px(26)

                But {
                    x: timelineContainer.axisX - width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: Theme.px(24)
                    implicitHeight: Theme.px(24)
                    leftPadding: 0
                    rightPadding: 0
                    enabled: !root.isTaskBusy

                    AppIcon {
                        anchors.centerIn: parent
                        source: "qrc:/GoalTracker/svg/plus.svg"
                        size: Theme.px(13)
                        color: Theme.fontColor
                    }

                    onClicked: root.startCreateTask(plusSlot.afterIdx)
                }
            }

            Label {
                text: "Добавить этап в этот промежуток"
                font.pixelSize: Theme.px(11)
                color: Theme.textSecondary
                Layout.fillWidth: true
            }
        }
    }

    Component {
        id: taskFormComponent

        SectionCard {
            id: formRoot

            title: root.creatingTask ? "Новый этап" : "Редактирование этапа"
            border.color: Theme.accent
            opacity: 0.0

            Component.onCompleted: appearAnim.start()

            ParallelAnimation {
                id: appearAnim

                NumberAnimation {
                    target: formRoot
                    property: "opacity"
                    from: 0.0
                    to: 1.0
                    duration: 180
                    easing.type: Easing.OutCubic
                }

                NumberAnimation {
                    target: formRoot
                    property: "scale"
                    from: 0.96
                    to: 1.0
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(10)

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(4)

                    Label {
                        text: "Название этапа *"
                        font.pixelSize: Theme.px(12)
                        font.weight: 600
                        color: Theme.textSecondary
                    }

                    TextField {
                        Layout.fillWidth: true
                        font.pixelSize: Theme.px(14)
                        font.weight: 600
                        placeholderText: "Например: Пройти пробный тест"
                        text: root.taskDraftTitle
                        onTextEdited: root.taskDraftTitle = text
                        background: Surface {
                            radius: Theme.px(8)
                            color: Theme.elevated
                            border.width: Theme.px(2)
                            border.color: root.taskDraftTitle.trim().length === 0 ? Theme.danger : (parent.activeFocus ? Theme.accent : (parent.hovered ? Theme.textSecondary : Theme.border))
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(4)

                    Label {
                        text: "Описание"
                        font.pixelSize: Theme.px(12)
                        font.weight: 600
                        color: Theme.textSecondary
                    }

                    TextArea {
                        Layout.fillWidth: true
                        implicitHeight: Theme.px(80)
                        placeholderText: "Детали выполнения этапа..."
                        text: root.taskDraftDesc
                        onTextChanged: {
                            if (text !== root.taskDraftDesc)
                                root.taskDraftDesc = text;
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(8)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.px(10)

                        Label {
                            text: "Срок выполнения:"
                            font.pixelSize: Theme.px(12)
                            font.weight: 600
                            color: Theme.textSecondary
                            Layout.fillWidth: true
                        }

                        DateTimeField {
                            id: taskDeadlineInput
                            property bool outOfBounds: {
                                if (!parsedDate)
                                    return false;
                                var ms = parsedDate.getTime();
                                return ms < root.taskMinTimestamp || ms > root.taskMaxTimestamp;
                            }

                            implicitWidth: Theme.px(155)
                            implicitHeight: Theme.px(36)
                            font.pixelSize: Theme.px(13)
                            font.weight: Font.Bold
                            allowEmpty: false
                            hasError: !isValid || outOfBounds

                            Component.onCompleted: text = Theme.formatDate(new Date(root.taskDraftTimestamp))

                            Connections {
                                target: root
                                function onTaskDraftTimestampChanged() {
                                    if (!taskDeadlineInput.activeFocus) {
                                        var formatted = Theme.formatDate(new Date(root.taskDraftTimestamp));
                                        if (taskDeadlineInput.text !== formatted)
                                            taskDeadlineInput.text = formatted;
                                    }
                                }
                            }

                            onTextEdited: {
                                if (parsedDate && !outOfBounds) {
                                    var stepMs = 5 * 60 * 1000;
                                    var snapped = Math.round(parsedDate.getTime() / stepMs) * stepMs;
                                    root.taskDraftTimestamp = Math.max(root.taskMinTimestamp, Math.min(root.taskMaxTimestamp, snapped));
                                } else if (outOfBounds) {
                                    Theme.showToast("Срок вне допустимого интервала между границами.", "warning");
                                }
                            }

                            onEditingFinished: {
                                if (parsedDate && !outOfBounds)
                                    text = Theme.formatDate(new Date(root.taskDraftTimestamp));
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        implicitHeight: Theme.px(26)

                        Slider {
                            id: taskDeadlineSlider
                            anchors.fill: parent
                            from: root.taskMinTimestamp
                            to: root.taskMaxTimestamp
                            stepSize: 5 * 60 * 1000
                            snapMode: Slider.SnapAlways
                            enabled: root.taskMaxTimestamp > root.taskMinTimestamp
                            value: root.taskDraftTimestamp
                            onMoved: {
                                root.taskDraftTimestamp = value;
                                taskDeadlineInput.text = Theme.formatDate(new Date(value));
                            }
                        }

                        Repeater {
                            model: root.dayTicksModel

                            delegate: Rectangle {
                                property real trackStart: taskDeadlineSlider.leftPadding
                                property real trackSpan: taskDeadlineSlider.availableWidth

                                x: trackStart + trackSpan * modelData.ratio - width / 2
                                anchors.verticalCenter: taskDeadlineSlider.verticalCenter
                                width: modelData.major ? Theme.px(3) : Theme.px(2)
                                height: modelData.major ? Theme.px(11) : Theme.px(7)
                                radius: width / 2
                                color: Theme.surface
                                border.width: 1
                                border.color: modelData.ratio <= taskDeadlineSlider.visualPosition ? Theme.accent : Theme.border
                            }
                        }
                    }

                    Item {
                        visible: root.dayTicksModel.length > 0
                        Layout.fillWidth: true
                        Layout.topMargin: -Theme.px(4)
                        implicitHeight: Theme.px(16)

                        Repeater {
                            model: root.dayTicksModel

                            delegate: Item {
                                property real trackStart: taskDeadlineSlider.leftPadding
                                property real trackSpan: taskDeadlineSlider.availableWidth

                                visible: modelData.major
                                x: trackStart + trackSpan * modelData.ratio - width / 2
                                width: tickLbl.implicitWidth + Theme.px(8)
                                height: parent.height

                                HoverHandler {
                                    id: tickHover
                                    cursorShape: Qt.PointingHandCursor
                                }

                                TapHandler {
                                    onTapped: {
                                        var targetMs = root.taskMinTimestamp + (root.taskMaxTimestamp - root.taskMinTimestamp) * modelData.ratio;
                                        var stepMs = 5 * 60 * 1000;
                                        var snapped = Math.round(targetMs / stepMs) * stepMs;
                                        root.taskDraftTimestamp = Math.max(root.taskMinTimestamp, Math.min(root.taskMaxTimestamp, snapped));
                                        taskDeadlineInput.text = Theme.formatDate(new Date(root.taskDraftTimestamp));
                                    }
                                }

                                Label {
                                    id: tickLbl
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    font.pixelSize: Theme.px(10)
                                    font.weight: tickHover.hovered ? Font.Bold : Font.Medium
                                    color: tickHover.hovered ? Theme.accent : Theme.textSecondary
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Label {
                            text: Theme.formatDate(new Date(root.taskMinTimestamp))
                            font.pixelSize: Theme.px(11)
                            color: Theme.textSecondary
                            Layout.fillWidth: true
                        }

                        Label {
                            text: Theme.formatDate(new Date(root.taskMaxTimestamp))
                            font.pixelSize: Theme.px(11)
                            color: Theme.textSecondary
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.px(4)
                    spacing: Theme.px(8)

                    But {
                        visible: !root.creatingTask && root.editingTaskIndex !== -1
                        implicitWidth: copyRow.implicitWidth + leftPadding + rightPadding

                        RowLayout {
                            id: copyRow
                            anchors.centerIn: parent
                            spacing: Theme.px(6)

                            AppIcon {
                                source: "qrc:/GoalTracker/svg/copy.svg"
                                size: Theme.px(14)
                                color: Theme.fontColor
                            }

                            Label {
                                text: "Копировать"
                                font.pixelSize: Theme.px(14)
                                font.weight: 500
                                color: Theme.fontColor
                            }
                        }

                        onClicked: {
                            let idxToCopy = root.editingTaskIndex;
                            root.cancelTaskEdit();
                            root.duplicateDraftTask(idxToCopy);
                        }
                    }

                    But {
                        visible: !root.creatingTask && root.editingTaskIndex !== -1
                        implicitWidth: delRow.implicitWidth + leftPadding + rightPadding

                        RowLayout {
                            id: delRow
                            anchors.centerIn: parent
                            spacing: Theme.px(6)

                            AppIcon {
                                source: "qrc:/GoalTracker/svg/delete.svg"
                                size: Theme.px(14)
                                color: Theme.dangerText
                            }

                            Label {
                                text: "Удалить"
                                font.pixelSize: Theme.px(14)
                                font.weight: 500
                                color: Theme.dangerText
                            }
                        }

                        onClicked: {
                            let idxToDel = root.editingTaskIndex;
                            root.cancelTaskEdit();
                            root.removeDraftTask(idxToDel);
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    But {
                        text: "Отмена"
                        onClicked: root.cancelTaskEdit()
                    }

                    But {
                        primary: true
                        enabled: root.taskDraftTitle.trim().length > 0 && !taskDeadlineInput.hasError
                        text: root.creatingTask ? "Добавить" : "Готово"
                        onClicked: root.saveTaskDraft()
                    }
                }
            }
        }
    }
}
