import GoalTracker

ColumnLayout {
    id: root

    property string goalStartDate: ""
    property string goalDeadline: ""
    property var tasks: []

    implicitWidth: Theme.px(200)
    spacing: Theme.px(6)

    property color completedColor: Theme.completed
    property color warningColor: Theme.deadline
    property color dangerColor: Theme.danger
    property color neutralColor: Theme.border

    property var now: Theme.currentTime
    property var startDate: root.now
    property var endDate: root.now
    onNowChanged: recalculate()

    property real taskProgress: 0.0
    property real timeProgress: 0.0
    property int totalTasks: 0
    property int completedTasks: 0
    property string leftStatusText: ""
    property string rightStatusText: ""
    property color statusColor: root.completedColor

    function parseDate(str) {
        if (!str)
            return null;
        var parts = str.split(/[.\s:]/);
        if (parts.length < 3)
            return null;
        return new Date(parseInt(parts[0]), parseInt(parts[1]) - 1, parseInt(parts[2]), parts[3] ? parseInt(parts[3]) : 23, parts[4] ? parseInt(parts[4]) : 59);
    }

    function formatShortDate(d) {
        if (!d)
            return "";
        var months = ["янв", "фев", "мар", "апр", "мая", "июн", "июл", "авг", "сен", "окт", "ноя", "дек"];
        return d.getDate() + " " + months[d.getMonth()];
    }

    function recalculate() {
        var list = root.tasks || [];
        var goalStart = parseDate(root.goalStartDate);
        var goalEnd = parseDate(root.goalDeadline) || root.now;
        var earliest = goalStart || goalEnd;

        var completedCount = 0;
        var overdueTask = null;
        var soonTask = null;

        for (var i = 0; i < list.length; i++) {
            var task = list[i];
            var d = parseDate(task.deadline);

            if (d && d < earliest) {
                earliest = d;
            }

            if (task.isCompleted) {
                completedCount++;
            } else if (d) {
                var daysLeft = Math.ceil((d - root.now) / (1000 * 60 * 60 * 24));
                if (daysLeft < 0) {
                    if (!overdueTask || d < parseDate(overdueTask.deadline)) {
                        overdueTask = task;
                    }
                } else if (daysLeft <= 3) {
                    if (!soonTask || d < parseDate(soonTask.deadline)) {
                        soonTask = task;
                    }
                }
            }
        }

        if (earliest >= goalEnd) {
            earliest = root.now < goalEnd ? root.now : new Date(goalEnd.getTime() - 86400000);
        }

        root.startDate = earliest;
        root.endDate = goalEnd;
        root.totalTasks = list.length;
        root.completedTasks = completedCount;
        root.taskProgress = list.length > 0 ? (completedCount / list.length) : 0.0;

        var totalSpan = root.endDate - root.startDate;
        root.timeProgress = totalSpan > 0 ? Math.max(0.0, Math.min(1.0, (root.now - root.startDate) / totalSpan)) : 0.0;

        if (list.length === 0) {
            root.leftStatusText = "Нет задач";
        } else {
            var pct = Math.round(root.taskProgress * 100);
            root.leftStatusText = completedCount + " из " + list.length + " (" + pct + "%)";
        }

        var daysToGoal = Math.ceil((root.endDate - root.now) / (1000 * 60 * 60 * 24));

        if (list.length > 0 && completedCount === list.length) {
            root.statusColor = root.completedColor;
            root.rightStatusText = "Выполнено";
        } else if (daysToGoal < 0) {
            root.statusColor = root.dangerColor;
            root.rightStatusText = "Просрочено на " + Math.abs(daysToGoal) + " дн.";
        } else if (overdueTask) {
            root.statusColor = root.dangerColor;
            root.rightStatusText = "Просрочена задача (" + formatShortDate(parseDate(overdueTask.deadline)) + ")";
        } else if (soonTask) {
            root.statusColor = root.warningColor;
            root.rightStatusText = "Этап до " + formatShortDate(parseDate(soonTask.deadline));
        } else if (list.length > 0 && (root.timeProgress > root.taskProgress + 0.15)) {
            root.statusColor = root.warningColor;
            root.rightStatusText = "Отставание • до " + formatShortDate(root.endDate);
        } else {
            root.statusColor = root.completedColor;
            root.rightStatusText = daysToGoal === 0 ? "Дедлайн сегодня" : "До " + formatShortDate(root.endDate) + " (" + daysToGoal + " дн.)";
        }
    }

    Component.onCompleted: recalculate()
    onTasksChanged: recalculate()
    onGoalStartDateChanged: recalculate()
    onGoalDeadlineChanged: recalculate()

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.px(8)

        Label {
            text: root.leftStatusText
            font.pixelSize: Theme.px(11)
            font.weight: Font.DemiBold
            color: Theme.textSecondary
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.preferredWidth: 1
        }

        Label {
            text: root.rightStatusText
            font.pixelSize: Theme.px(11)
            font.weight: Font.DemiBold
            color: Theme.textSafe(root.statusColor)
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignRight
            Layout.fillWidth: true
            Layout.preferredWidth: 1.5
        }
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: Theme.px(14)

        Rectangle {
            id: track
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: Theme.px(6)
            radius: height / 2
            color: root.neutralColor

            Rectangle {
                width: parent.width * root.taskProgress
                height: parent.height
                radius: height / 2
                color: root.statusColor
                Behavior on width {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }

        Repeater {
            model: root.tasks

            Rectangle {
                readonly property var taskDate: root.parseDate(modelData.deadline)
                readonly property real span: root.endDate - root.startDate
                readonly property real norm: (taskDate && span > 0) ? Math.max(0.0, Math.min(1.0, (taskDate - root.startDate) / span)) : 0.0

                visible: taskDate !== null
                width: Theme.px(2)
                height: Theme.px(10)
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(parent.width - width, norm * parent.width - width / 2))
                color: modelData.isCompleted ? root.completedColor : Theme.textSecondary
                opacity: modelData.isCompleted ? 0.9 : 0.55
            }
        }

        Rectangle {
            width: Theme.px(4)
            height: Theme.px(14)
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(parent.width - width, root.timeProgress * parent.width - width / 2))
            color: Qt.alpha(Theme.fontColor, 0.7)
            border.width: Theme.px(1)
            border.color: Theme.surface

            SequentialAnimation on opacity {
                running: root.visible && root.timeProgress > 0.0 && root.timeProgress < 1.0
                loops: Animation.Infinite
                NumberAnimation {
                    from: 0.95
                    to: 0.45
                    duration: 1400
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    from: 0.45
                    to: 0.95
                    duration: 1400
                    easing.type: Easing.InOutSine
                }
            }
        }
    }
}
