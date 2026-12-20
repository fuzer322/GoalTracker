import QtQuick
import QtQuick.Controls as QQC
import GoalTracker

AppPage {
    id: root

    property var goalModel
    property int goalId: -1
    signal backRequested

    property var currentGoal: null
    property bool editMode: false

    property string draftTitle: ""
    property string draftDesc: ""

    property int editingTaskId: -1
    property bool creatingTask: false
    property int insertAfterIndex: -1
    property string taskDraftTitle: ""
    property string taskDraftDesc: ""
    property real taskDraftTimestamp: 0
    property real taskMinTimestamp: 0
    property real taskMaxTimestamp: 0

    readonly property bool isTaskBusy: root.editingTaskId !== -1 || root.creatingTask

    function parseDbDate(str) {
        if (!str)
            return null;
        var parts = str.trim().split(/[.\s:]/);
        if (parts.length < 3)
            return null;
        var y = parseInt(parts[0], 10);
        var m = parseInt(parts[1], 10) - 1;
        var d = parseInt(parts[2], 10);
        var hh = parts[3] ? parseInt(parts[3], 10) : 0;
        var mm = parts[4] ? parseInt(parts[4], 10) : 0;
        var dt = new Date(y, m, d, hh, mm, 0, 0);
        return isNaN(dt.getTime()) ? null : dt;
    }

    function toDbDateTime(dt) {
        if (!dt)
            return "";
        var y = dt.getFullYear();
        var m = String(dt.getMonth() + 1).padStart(2, "0");
        var d = String(dt.getDate()).padStart(2, "0");
        var hh = String(dt.getHours()).padStart(2, "0");
        var mm = String(dt.getMinutes()).padStart(2, "0");
        return y + "." + m + "." + d + " " + hh + ":" + mm;
    }

    function toRuDateTime(dt) {
        if (!dt)
            return "";
        var d = String(dt.getDate()).padStart(2, "0");
        var m = String(dt.getMonth() + 1).padStart(2, "0");
        var y = dt.getFullYear();
        var hh = String(dt.getHours()).padStart(2, "0");
        var mm = String(dt.getMinutes()).padStart(2, "0");
        return d + "." + m + "." + y + " " + hh + ":" + mm;
    }

    readonly property var taskList: root.currentGoal ? (root.currentGoal.tasks || []) : []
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
            return parseDbDate(root.currentGoal ? root.currentGoal.startDate : "");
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

        if (startDt && endDt && startDt.getTime() >= endDt.getTime()) {
            return "Дата старта цели должна быть строго раньше дедлайна цели";
        }

        if (root.taskList.length > 0) {
            var firstTaskDt = parseDbDate(root.taskList[0].deadline);
            if (startDt && firstTaskDt && startDt.getTime() >= firstTaskDt.getTime()) {
                return "Старт цели должен быть строго раньше первой задачи (" + Theme.formatRuDateTime(root.taskList[0].deadline) + ")";
            }

            var lastTaskDt = parseDbDate(root.taskList[root.taskList.length - 1].deadline);
            if (endDt && lastTaskDt && endDt.getTime() <= lastTaskDt.getTime()) {
                return "Дедлайн цели должен быть строго позже последней задачи (" + Theme.formatRuDateTime(root.taskList[root.taskList.length - 1].deadline) + ")";
            }
        }
        return "";
    }

    readonly property bool canSaveGoal: root.editMode && !root.isTaskBusy && root.goalValidationError === ""

    function loadGoalFromModel() {
        if (!root.goalModel || root.goalId === -1) {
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
        root.currentGoal = null;
    }

    function enterEditMode() {
        if (!root.currentGoal)
            root.loadGoalFromModel();
        if (!root.currentGoal)
            return;

        root.cancelTaskEdit();
        root.draftTitle = root.currentGoal.title || "";
        root.draftDesc = root.currentGoal.desc || "";
        goalStartField.text = Theme.formatRuDateTime(root.currentGoal.startDate);
        goalDeadlineField.text = Theme.formatRuDateTime(root.currentGoal.deadline);
        root.editMode = true;
    }

    function openTaskForEditById(targetTaskId) {
        root.enterEditMode();
        for (var i = 0; i < root.taskList.length; i++) {
            if (root.taskList[i].id === targetTaskId) {
                root.startEditTask(i);
                return;
            }
        }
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
        var startToSave = goalStartField.text.trim() === "" ? toDbDateTime(new Date()) : toDbDateTime(goalStartField.parsedDate);
        var deadlineToSave = toDbDateTime(goalDeadlineField.parsedDate);

        root.goalModel.editGoal(root.currentGoal.id, root.draftTitle.trim(), root.draftDesc.trim(), deadlineToSave, root.currentGoal.status, startToSave);
        root.editMode = false;
        root.cancelTaskEdit();
        Theme.showToast("Изменения цели сохранены.", "success");
    }

    function cancelTaskEdit() {
        root.editingTaskId = -1;
        root.creatingTask = false;
        root.insertAfterIndex = -1;
        root.taskDraftTitle = "";
        root.taskDraftDesc = "";
    }

    function computeStrictHourBounds(leftMs, rightMs) {
        var hourMs = 3600 * 1000;
        var minT = (Math.floor(leftMs / hourMs) + 1) * hourMs;
        var maxT = (Math.ceil(rightMs / hourMs) - 1) * hourMs;
        if (minT > maxT)
            return null;
        return {
            min: minT,
            max: maxT
        };
    }

    function getGoalBoundaryMs() {
        var startDt = root.editMode ? root.effectiveStartDate : parseDbDate(root.currentGoal.startDate);
        var endDt = (root.editMode && goalDeadlineField.parsedDate) ? goalDeadlineField.parsedDate : parseDbDate(root.currentGoal.deadline);
        return {
            startMs: startDt ? startDt.getTime() : Date.now(),
            endMs: endDt ? endDt.getTime() : (Date.now() + 86400000)
        };
    }

    function startCreateTask(afterIndex) {
        if (root.isTaskBusy || !root.currentGoal)
            return;
        var goalBounds = getGoalBoundaryMs();
        var leftMs = afterIndex >= 0 ? parseDbDate(root.taskList[afterIndex].deadline).getTime() : goalBounds.startMs;
        var rightMs = (afterIndex + 1 < root.taskList.length) ? parseDbDate(root.taskList[afterIndex + 1].deadline).getTime() : goalBounds.endMs;

        var bounds = computeStrictHourBounds(leftMs, rightMs);
        if (!bounds) {
            Theme.showToast("Между соседними границами недостаточно времени для вставки нового этапа (нужен интервал больше 1 часа).", "warning");
            return;
        }

        root.insertAfterIndex = afterIndex;
        root.taskMinTimestamp = bounds.min;
        root.taskMaxTimestamp = bounds.max;
        var hourMs = 3600 * 1000;
        var mid = Math.round(((bounds.min + bounds.max) / 2) / hourMs) * hourMs;
        root.taskDraftTimestamp = Math.max(bounds.min, Math.min(bounds.max, mid));
        root.taskDraftTitle = "";
        root.taskDraftDesc = "";
        root.creatingTask = true;
    }

    function startEditTask(taskIndex) {
        if (root.isTaskBusy || !root.currentGoal)
            return;
        var task = root.taskList[taskIndex];
        var goalBounds = getGoalBoundaryMs();

        var leftMs = taskIndex > 0 ? parseDbDate(root.taskList[taskIndex - 1].deadline).getTime() : goalBounds.startMs;
        var rightMs = (taskIndex + 1 < root.taskList.length) ? parseDbDate(root.taskList[taskIndex + 1].deadline).getTime() : goalBounds.endMs;

        var curMs = parseDbDate(task.deadline).getTime();
        var bounds = computeStrictHourBounds(leftMs, rightMs);

        if (!bounds) {
            bounds = {
                min: curMs,
                max: curMs
            };
        }

        root.editingTaskId = task.id;
        root.taskMinTimestamp = bounds.min;
        root.taskMaxTimestamp = bounds.max;
        root.taskDraftTimestamp = Math.max(bounds.min, Math.min(bounds.max, curMs));
        root.taskDraftTitle = task.title || "";
        root.taskDraftDesc = task.desc || "";
    }

    function saveTaskDraft() {
        if (root.taskDraftTitle.trim().length === 0)
            return;
        var deadlineDb = toDbDateTime(new Date(root.taskDraftTimestamp));
        if (root.creatingTask) {
            DatabaseManager.addTask(root.goalId, root.taskDraftTitle.trim(), root.taskDraftDesc.trim(), deadlineDb);
        } else if (root.editingTaskId !== -1) {
            DatabaseManager.updateTask(root.editingTaskId, root.taskDraftTitle.trim(), root.taskDraftDesc.trim(), deadlineDb);
        }
        root.cancelTaskEdit();
    }

    onGoalIdChanged: {
        root.editMode = false;
        root.cancelTaskEdit();
        root.loadGoalFromModel();
    }

    onGoalModelChanged: root.loadGoalFromModel()

    Connections {
        target: root.goalModel

        function onModelReset() {
            root.loadGoalFromModel();
        }

        function onDataChanged() {
            root.loadGoalFromModel();
        }
    }

    Connections {
        target: DatabaseManager

        function onGoalsChanged() {
            if (root.goalModel)
                root.goalModel.refreshGoals();
            root.loadGoalFromModel();
        }

        function onTasksChanged(changedGoalId) {
            if (changedGoalId === root.goalId) {
                if (root.goalModel)
                    root.goalModel.refreshGoals();
                root.loadGoalFromModel();
            }
        }
    }

    title: root.editMode ? "Редактирование цели" : (root.currentGoal ? root.currentGoal.title : "Цель")
    subTitle: {
        if (!root.currentGoal)
            return "";
        if (root.editMode)
            return "Настройте параметры цели или отредактируйте этапы на таймлайне";
        var statusStr = root.currentGoal.isArchived ? "В архиве (" + root.currentGoal.status + ")" : root.currentGoal.status;
        return "Статус: " + statusStr + "  •  Срок: " + Theme.formatRuDateTime(root.currentGoal.deadline);
    }

    headerActions: RowLayout {
        spacing: Theme.px(8)

        But {
            visible: !root.editMode
            text: "← Назад"
            onClicked: root.backRequested()
        }

        But {
            id: moreBtn
            visible: !root.editMode
            implicitWidth: Theme.px(42)
            text: "⋯"
            onClicked: actionsMenu.open()

            QQC.Popup {
                id: actionsMenu
                x: parent.width - width
                y: parent.height + Theme.px(4)
                width: Theme.px(210)
                padding: Theme.px(6)

                background: Surface {
                    radius: Theme.px(10)
                    color: Theme.elevated
                    border.width: Theme.px(1)
                    border.color: Theme.border
                }

                enter: Transition {
                    NumberAnimation {
                        property: "opacity"
                        from: 0.0
                        to: 1.0
                        duration: 140
                        easing.type: Easing.OutCubic
                    }

                    NumberAnimation {
                        property: "y"
                        from: moreBtn.height - Theme.px(4)
                        to: moreBtn.height + Theme.px(4)
                        duration: 150
                        easing.type: Easing.OutCubic
                    }
                }

                exit: Transition {
                    NumberAnimation {
                        property: "opacity"
                        from: 1.0
                        to: 0.0
                        duration: 110
                        easing.type: Easing.InCubic
                    }
                }

                contentItem: ColumnLayout {
                    spacing: Theme.px(4)

                    Repeater {
                        model: {
                            var isCancelled = root.currentGoal && root.currentGoal.status === "Отменена";
                            var isArchived = root.currentGoal && root.currentGoal.isArchived;
                            return [
                                {
                                    label: "Редактировать",
                                    action: "edit",
                                    icon: "qrc:/GoalTracker/svg/edit.svg",
                                    danger: false
                                },
                                {
                                    label: "Копировать цель",
                                    action: "copy",
                                    icon: "qrc:/GoalTracker/svg/copy.svg",
                                    danger: false
                                },
                                {
                                    label: isArchived ? "Вернуть из архива" : "В архив",
                                    action: "archive",
                                    icon: "qrc:/GoalTracker/svg/archive.svg",
                                    danger: false
                                },
                                {
                                    label: isCancelled ? "Возобновить цель" : "Отменить цель",
                                    action: "cancelToggle",
                                    icon: "qrc:/GoalTracker/svg/warn.svg",
                                    danger: false
                                },
                                {
                                    label: "Удалить цель",
                                    action: "delete",
                                    icon: "qrc:/GoalTracker/svg/delete.svg",
                                    danger: true
                                }
                            ];
                        }

                        delegate: ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Theme.px(4)

                            Surface {
                                visible: modelData.danger
                                Layout.fillWidth: true
                                Layout.preferredHeight: Theme.px(1)
                                radius: 0
                                color: Theme.border
                            }

                            QQC.AbstractButton {
                                id: menuItemBtn
                                Layout.fillWidth: true
                                implicitHeight: Theme.px(34)

                                HoverHandler {
                                    cursorShape: Qt.PointingHandCursor
                                }

                                background: Surface {
                                    radius: Theme.px(6)
                                    color: menuItemBtn.hovered ? (modelData.danger ? Qt.alpha(Theme.danger, 0.14) : Theme.accentSoft) : "transparent"
                                }

                                contentItem: RowLayout {
                                    spacing: Theme.px(8)

                                    AppIcon {
                                        Layout.leftMargin: Theme.px(8)
                                        source: modelData.icon
                                        size: Theme.px(14)
                                        color: modelData.danger ? Theme.dangerText : Theme.fontColor
                                    }

                                    Label {
                                        Layout.fillWidth: true
                                        Layout.rightMargin: Theme.px(8)
                                        text: modelData.label
                                        font.pixelSize: Theme.px(13)
                                        font.weight: 500
                                        color: modelData.danger ? Theme.dangerText : Theme.fontColor
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                                onClicked: {
                                    actionsMenu.close();
                                    if (!root.currentGoal)
                                        return;
                                    if (modelData.action === "edit") {
                                        root.enterEditMode();
                                    } else if (modelData.action === "copy") {
                                        root.goalModel.duplicateGoal(root.currentGoal.id);
                                        Theme.showToast("Создана копия цели в общем списке.", "info");
                                    } else if (modelData.action === "archive") {
                                        var wasArchived = root.currentGoal.isArchived;
                                        root.goalModel.toggleArchive(root.currentGoal.id, !wasArchived);
                                        Theme.showToast(wasArchived ? "Цель возвращена из архива." : "Цель перенесена в архив.", "info");
                                    } else if (modelData.action === "cancelToggle") {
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
                                    } else if (modelData.action === "delete") {
                                        deleteGoalDialog.open();
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        But {
            visible: root.editMode
            primary: true
            text: "Сохранить"
            onClicked: root.saveGoalChanges()
        }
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
                        if (root.editMode && text !== root.draftDesc) {
                            root.draftDesc = text;
                        }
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
        subTitle: root.editMode ? "Нажмите «+» на шкале для вставки этапа строго между границами или кликните по задаче для правки" : "Нажмите на актуальный этап, чтобы отметить выполнение, или на последний выполненный, чтобы отменить"

        Item {
            id: timelineContainer
            Layout.fillWidth: true
            implicitHeight: timelineColumn.implicitHeight
            readonly property real axisX: Theme.px(22)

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
                        return parent.height * ((root.lastCompletedIndex + 1) / (total + 1));
                    }

                    Behavior on height {
                        NumberAnimation {
                            duration: 220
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
                        text: "Старт: " + (root.editMode ? (goalStartField.text.trim() === "" ? "Сейчас" : goalStartField.text) : (root.currentGoal ? Theme.formatRuDateTime(root.currentGoal.startDate) : ""))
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

                Loader {
                    active: root.creatingTask && root.insertAfterIndex === -1
                    visible: active
                    Layout.fillWidth: true
                    sourceComponent: taskFormComponent
                }

                Repeater {
                    model: root.taskList

                    delegate: ColumnLayout {
                        id: taskRowWrapper
                        Layout.fillWidth: true
                        spacing: Theme.px(10)
                        readonly property int taskIndex: index
                        readonly property var taskObj: modelData
                        readonly property bool isDone: Boolean(taskObj.isCompleted)
                        readonly property bool isCurrent: !isDone && (taskIndex === root.firstActiveIndex)
                        readonly property bool isLastDone: isDone && (taskIndex === root.lastCompletedIndex)
                        readonly property bool isThisTaskEditing: root.editingTaskId === taskObj.id

                        RowLayout {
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
                                Layout.fillWidth: true
                                clickable: !root.isTaskBusy
                                border.color: taskRowWrapper.isThisTaskEditing || taskRowWrapper.isCurrent ? Theme.accent : Theme.border

                                onClicked: {
                                    if (root.editMode) {
                                        if (!root.isTaskBusy) {
                                            root.startEditTask(taskRowWrapper.taskIndex);
                                        }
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
                                    visible: !taskRowWrapper.isThisTaskEditing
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
                                            text: Theme.formatRuDateTime(taskRowWrapper.taskObj.deadline)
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

                                Loader {
                                    active: taskRowWrapper.isThisTaskEditing
                                    visible: active
                                    Layout.fillWidth: true
                                    sourceComponent: taskFormComponent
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

                        Loader {
                            active: root.creatingTask && root.insertAfterIndex === taskRowWrapper.taskIndex
                            visible: active
                            Layout.fillWidth: true
                            sourceComponent: taskFormComponent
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
                        text: "Финиш (дедлайн цели): " + (root.editMode ? goalDeadlineField.text : (root.currentGoal ? Theme.formatRuDateTime(root.currentGoal.deadline) : ""))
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
            opacity: root.isTaskBusy ? 0.35 : 1.0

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

        RowLayout {
            id: formRoot
            Layout.fillWidth: true
            spacing: 0
            opacity: 0.0

            Component.onCompleted: {
                appearAnim.start();
            }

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
                    target: formTranslate
                    property: "y"
                    from: -Theme.px(8)
                    to: 0
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }

            transform: Translate {
                id: formTranslate
            }

            Item {
                visible: root.creatingTask
                Layout.preferredWidth: Theme.px(44)
                Layout.fillHeight: true
            }

            SectionCard {
                Layout.fillWidth: true
                title: root.creatingTask ? "Новый этап" : "Редактирование этапа"
                border.color: Theme.accent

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
                        spacing: Theme.px(6)

                        RowLayout {
                            Layout.fillWidth: true

                            Label {
                                text: "Срок выполнения:"
                                font.pixelSize: Theme.px(12)
                                font.weight: 600
                                color: Theme.textSecondary
                                Layout.fillWidth: true
                            }

                            Label {
                                text: root.toRuDateTime(new Date(root.taskDraftTimestamp))
                                font.pixelSize: Theme.px(13)
                                font.weight: Font.Bold
                                color: Theme.accent
                            }
                        }

                        Slider {
                            Layout.fillWidth: true
                            from: root.taskMinTimestamp
                            to: root.taskMaxTimestamp
                            stepSize: 3600 * 1000
                            snapMode: Slider.SnapAlways
                            enabled: root.taskMaxTimestamp > root.taskMinTimestamp
                            value: root.taskDraftTimestamp
                            onMoved: root.taskDraftTimestamp = value
                        }

                        RowLayout {
                            Layout.fillWidth: true

                            Label {
                                text: root.toRuDateTime(new Date(root.taskMinTimestamp))
                                font.pixelSize: Theme.px(11)
                                color: Theme.textSecondary
                                Layout.fillWidth: true
                            }

                            Label {
                                text: root.toRuDateTime(new Date(root.taskMaxTimestamp))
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
                            visible: !root.creatingTask && root.editingTaskId !== -1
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
                                let idToCopy = root.editingTaskId;
                                root.cancelTaskEdit();
                                if (DatabaseManager.copyTask(idToCopy) === -1) {
                                    Theme.showToast("Недостаточно времени после этого этапа для создания копии (нужен интервал больше 1 часа).", "warning");
                                }
                            }
                        }

                        But {
                            visible: !root.creatingTask && root.editingTaskId !== -1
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
                                let idToDel = root.editingTaskId;
                                root.cancelTaskEdit();
                                DatabaseManager.deleteTask(idToDel);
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
                            enabled: root.taskDraftTitle.trim().length > 0
                            text: root.creatingTask ? "Добавить" : "Готово"
                            onClicked: root.saveTaskDraft()
                        }
                    }
                }
            }
        }
    }
}
