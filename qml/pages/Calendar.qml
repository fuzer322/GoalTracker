import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import GoalTracker

AppPage {
    id: root

    property var goalModel
    property int zoomLevel: 0
    property int displayYear: Theme.currentTime.getFullYear()
    property int displayMonth: Theme.currentTime.getMonth()
    property date selectedDate: stripTime(Theme.currentTime)
    property var eventsByDay: ({})
    property var heatByDay: ({})
    property var monthGridCells: []
    property real gridFadeOpacity: 1.0

    readonly property var monthNames: ["Январь", "Февраль", "Март", "Апрель", "Май", "Июнь", "Июль", "Август", "Сентябрь", "Октябрь", "Ноябрь", "Декабрь"]
    readonly property var monthNamesGen: ["января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря"]
    readonly property var weekDayShort: ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
    readonly property var selectedDayEvents: root.eventsByDay[dayKey(root.selectedDate)] || []
    readonly property string headerPeriodText: {
        if (root.zoomLevel === 0)
            return monthNames[root.displayMonth] + " " + root.displayYear;
        if (root.zoomLevel === 1)
            return String(root.displayYear);
        var decadeStart = Math.floor(root.displayYear / 10) * 10;
        return decadeStart + " – " + (decadeStart + 9);
    }

    signal switchToWeek
    signal openGoalRequested(int goalId, int taskId)

    title: "Календарь"
    subTitle: "Планирование этапов по месяцам и ближайшим 7 дням"

    Component.onCompleted: rebuildAllEvents()
    onGoalModelChanged: rebuildAllEvents()

    function stripTime(d) {
        return new Date(d.getFullYear(), d.getMonth(), d.getDate(), 0, 0, 0, 0);
    }

    function dayKey(d) {
        var y = d.getFullYear();
        var m = String(d.getMonth() + 1).padStart(2, "0");
        var day = String(d.getDate()).padStart(2, "0");
        return y + "-" + m + "-" + day;
    }

    function isSameDay(a, b) {
        return a && b && a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    function tasksPlural(n) {
        var mod100 = n % 100;
        var mod10 = n % 10;
        if (mod100 >= 11 && mod100 <= 14)
            return n + " задач";
        if (mod10 === 1)
            return n + " задача";
        if (mod10 >= 2 && mod10 <= 4)
            return n + " задачи";
        return n + " задач";
    }

    function heatmapColor(score) {
        if (!score || score <= 0)
            return "transparent";
        if (score < 1.5)
            return Qt.alpha(Theme.accent, 0.04);
        if (score < 3.0)
            return Qt.alpha(Theme.accent, 0.11);
        if (score < 5.0)
            return Qt.alpha(Theme.accent, 0.19);
        return Qt.alpha(Theme.accent, 0.28);
    }

    function resetZoom() {
        root.zoomLevel = 0;
        rebuildGrid();
    }

    function goToToday() {
        var now = stripTime(Theme.currentTime);
        root.displayYear = now.getFullYear();
        root.displayMonth = now.getMonth();
        root.selectedDate = now;
        root.zoomLevel = 0;
        rebuildGrid();
    }

    function shiftPeriod(step) {
        if (root.zoomLevel === 0) {
            var d = new Date(root.displayYear, root.displayMonth + step, 1);
            root.displayYear = d.getFullYear();
            root.displayMonth = d.getMonth();
        } else if (root.zoomLevel === 1) {
            root.displayYear += step;
        } else {
            root.displayYear += step * 10;
        }
        rebuildGrid();
        gridPulseAnim.restart();
    }

    function rebuildAllEvents() {
        var map = {};
        var heat = {};
        if (!root.goalModel) {
            root.eventsByDay = map;
            root.heatByDay = heat;
            rebuildGrid();
            return;
        }

        function addHeat(dateObj, delta) {
            var k = dayKey(dateObj);
            heat[k] = (heat[k] || 0) + delta;
        }

        var count = root.goalModel.rowCount();
        for (var i = 0; i < count; i++) {
            var idx = root.goalModel.index(i, 0);
            var isArchived = Boolean(root.goalModel.data(idx, GoalModel.IsArchivedRole));
            var status = root.goalModel.data(idx, GoalModel.StatusRole);
            if (isArchived || status !== "Активна")
                continue;

            var goalId = root.goalModel.data(idx, GoalModel.IdRole);
            var goalTitle = root.goalModel.data(idx, GoalModel.TitleRole);
            var tasks = root.goalModel.data(idx, GoalModel.TasksRole) || [];

            var firstUncompletedIdx = -1;
            for (var k = 0; k < tasks.length; k++) {
                if (!tasks[k].isCompleted) {
                    firstUncompletedIdx = k;
                    break;
                }
            }

            for (var j = 0; j < tasks.length; j++) {
                var t = tasks[j];
                var dt = Theme.parseDate(t.deadline);
                if (!dt)
                    continue;

                var isDone = Boolean(t.isCompleted);
                if (!isDone) {
                    var day0 = stripTime(dt);
                    addHeat(day0, 2.0);
                    addHeat(new Date(day0.getFullYear(), day0.getMonth(), day0.getDate() - 1), 0.6);
                    addHeat(new Date(day0.getFullYear(), day0.getMonth(), day0.getDate() + 1), 0.6);
                }

                var key = dayKey(dt);
                if (!map[key])
                    map[key] = [];

                var isCurrent = !isDone && (j === firstUncompletedIdx);
                var hh = String(dt.getHours()).padStart(2, "0");
                var mm = String(dt.getMinutes()).padStart(2, "0");

                map[key].push({
                    taskId: t.id,
                    goalId: goalId,
                    title: t.title || "",
                    desc: t.desc || "",
                    goalTitle: goalTitle || "",
                    timeStr: hh + ":" + mm,
                    timestamp: dt.getTime(),
                    isDone: isDone,
                    isCurrent: isCurrent
                });
            }
        }

        function eventRank(ev) {
            return ev.isCurrent ? 0 : (!ev.isDone ? 1 : 2);
        }

        for (var dKey in map) {
            map[dKey].sort(function (a, b) {
                var rDiff = eventRank(a) - eventRank(b);
                return rDiff !== 0 ? rDiff : (a.timestamp - b.timestamp);
            });
        }

        root.eventsByDay = map;
        root.heatByDay = heat;
        rebuildGrid();
    }

    function rebuildGrid() {
        var today = stripTime(Theme.currentTime);
        var firstOfMonth = new Date(root.displayYear, root.displayMonth, 1);
        var startOffset = (firstOfMonth.getDay() + 6) % 7;
        var gridStart = new Date(root.displayYear, root.displayMonth, 1 - startOffset);

        var cells = [];
        for (var i = 0; i < 42; i++) {
            var d = new Date(gridStart.getFullYear(), gridStart.getMonth(), gridStart.getDate() + i);
            var key = dayKey(d);
            cells.push({
                date: d,
                key: key,
                dayNum: d.getDate(),
                inCurrentMonth: d.getMonth() === root.displayMonth,
                isToday: isSameDay(d, today),
                events: root.eventsByDay[key] || [],
                heatScore: root.heatByDay[key] || 0
            });
        }
        root.monthGridCells = cells;
    }

    function monthSummary(year, month) {
        var total = 0;
        var done = 0;
        var goalSet = {};
        var prefix = year + "-" + String(month + 1).padStart(2, "0") + "-";
        for (var key in root.eventsByDay) {
            if (key.indexOf(prefix) === 0) {
                var list = root.eventsByDay[key];
                for (var i = 0; i < list.length; i++) {
                    total++;
                    if (list[i].isDone)
                        done++;
                    goalSet[list[i].goalId] = true;
                }
            }
        }
        var midKey = dayKey(new Date(year, month, 15));
        return {
            total: total,
            done: done,
            goalsCount: Object.keys(goalSet).length,
            heatScore: root.heatByDay[midKey] || 0
        };
    }

    NumberAnimation {
        id: gridPulseAnim

        target: root
        property: "gridFadeOpacity"
        from: 0.35
        to: 1.0
        duration: 180
        easing.type: Easing.OutCubic
    }

    Connections {
        target: root.goalModel

        function onModelReset() {
            root.rebuildAllEvents();
        }

        function onDataChanged() {
            root.rebuildAllEvents();
        }
    }

    headerActions: RowLayout {
        spacing: Theme.px(8)

        But {
            text: "Режим: Месяц"
            onClicked: root.switchToWeek()
        }

        But {
            text: "Сегодня, " + Theme.currentTime.getDate() + " " + root.monthNamesGen[Theme.currentTime.getMonth()].slice(0, 3) + "."
            onClicked: root.goToToday()
        }
    }

    QQC.Dialog {
        id: dayDetailsDialog

        property bool modalCounted: false

        anchors.centerIn: QQC.Overlay.overlay
        width: Math.min(root.width - Theme.px(32), Theme.px(480))
        padding: Theme.px(20)
        modal: true
        focus: true
        closePolicy: QQC.Popup.CloseOnEscape | QQC.Popup.CloseOnPressOutside

        onAboutToShow: {
            if (!modalCounted) {
                modalCounted = true;
                Theme.modalCount++;
            }
        }

        onAboutToHide: {
            if (modalCounted) {
                modalCounted = false;
                Theme.modalCount = Math.max(0, Theme.modalCount - 1);
            }
        }

        QQC.Overlay.modal: Rectangle {
            color: Qt.alpha("#000000", 0.32)

            Behavior on color {
                ColorAnimation {
                    duration: 180
                }
            }
        }

        enter: Transition {
            NumberAnimation {
                property: "opacity"
                from: 0.0
                to: 1.0
                duration: 160
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                property: "scale"
                from: 0.94
                to: 1.0
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        exit: Transition {
            NumberAnimation {
                property: "opacity"
                from: 1.0
                to: 0.0
                duration: 130
                easing.type: Easing.InCubic
            }

            NumberAnimation {
                property: "scale"
                from: 1.0
                to: 0.96
                duration: 130
                easing.type: Easing.InCubic
            }
        }

        background: Surface {
            radius: Theme.px(12)
            color: Theme.surface
            border.width: Theme.px(2)
            border.color: Theme.border
        }

        contentItem: ColumnLayout {
            width: dayDetailsDialog.availableWidth
            spacing: Theme.px(12)

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.px(12)

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(2)

                    Label {
                        text: root.selectedDate.getDate() + " " + root.monthNamesGen[root.selectedDate.getMonth()] + " " + root.selectedDate.getFullYear()
                        font.pixelSize: Theme.px(16)
                        font.weight: Font.Bold
                        Layout.fillWidth: true
                    }

                    Label {
                        text: root.selectedDayEvents.length > 0 ? ("Запланировано этапов: " + root.selectedDayEvents.length) : "На этот день этапов не запланировано"
                        font.pixelSize: Theme.px(12)
                        color: Theme.textSecondary
                        Layout.fillWidth: true
                    }
                }

                But {
                    Layout.alignment: Qt.AlignTop | Qt.AlignRight
                    implicitWidth: Theme.px(32)
                    implicitHeight: Theme.px(32)
                    leftPadding: 0
                    rightPadding: 0

                    AppIcon {
                        anchors.centerIn: parent
                        source: "qrc:/GoalTracker/svg/plus.svg"
                        size: Theme.px(14)
                        rotation: 45
                        color: Theme.textSecondary
                    }

                    onClicked: dayDetailsDialog.close()
                }
            }

            Surface {
                visible: root.selectedDayEvents.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.px(1)
                radius: 0
                color: Theme.border
            }

            Flickable {
                visible: root.selectedDayEvents.length > 0
                Layout.fillWidth: true
                implicitHeight: Math.min(dayEventsCol.implicitHeight, Theme.px(340))
                contentHeight: dayEventsCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: dayEventsCol

                    width: parent.width
                    spacing: Theme.px(8)

                    Repeater {
                        model: root.selectedDayEvents

                        delegate: CalendarTaskCard {
                            Layout.fillWidth: true
                            taskEvent: modelData
                            compact: false
                            onClicked: {
                                var gId = modelData.goalId;
                                var tId = modelData.taskId;
                                dayDetailsDialog.close();
                                root.openGoalRequested(gId, tId);
                            }
                        }
                    }
                }
            }
        }
    }

    Surface {
        Layout.fillWidth: true
        implicitHeight: navRow.height + Theme.px(28) + bodyArea.height + Theme.px(12)
        radius: Theme.px(10)
        color: Theme.elevated
        border.width: Theme.px(1)
        border.color: Theme.border

        RowLayout {
            id: navRow

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theme.px(14)
            height: Theme.px(36)
            spacing: Theme.px(8)

            But {
                implicitWidth: Theme.px(36)
                implicitHeight: Theme.px(36)
                leftPadding: 0
                rightPadding: 0

                AppIcon {
                    anchors.centerIn: parent
                    source: "qrc:/GoalTracker/svg/chevron-down.svg"
                    size: Theme.px(16)
                    rotation: 90
                    color: Theme.fontColor
                }

                onClicked: root.shiftPeriod(-1)
            }

            But {
                Layout.fillWidth: true
                implicitHeight: Theme.px(36)
                enabled: root.zoomLevel < 2

                Label {
                    anchors.centerIn: parent
                    text: root.headerPeriodText
                    font.pixelSize: Theme.px(15)
                    font.weight: 700
                    color: Theme.fontColor
                }

                onClicked: {
                    if (root.zoomLevel < 2)
                        root.zoomLevel += 1;
                }
            }

            But {
                implicitWidth: Theme.px(36)
                implicitHeight: Theme.px(36)
                leftPadding: 0
                rightPadding: 0

                AppIcon {
                    anchors.centerIn: parent
                    source: "qrc:/GoalTracker/svg/chevron-down.svg"
                    size: Theme.px(16)
                    rotation: -90
                    color: Theme.fontColor
                }

                onClicked: root.shiftPeriod(1)
            }
        }

        Item {
            id: bodyArea

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: navRow.bottom
            anchors.margins: Theme.px(14)
            anchors.topMargin: Theme.px(12)
            height: tableBox.headerH + tableBox.rowH * 6
            opacity: root.gridFadeOpacity
            layer.enabled: opacity < 1.0

            Item {
                id: tableBox

                readonly property real headerH: Theme.px(30)
                readonly property real cellW: width / 7.0
                readonly property real rowH: Theme.px(84)

                anchors.fill: parent
                opacity: root.zoomLevel === 0 ? 1 : 0
                visible: opacity > 0
                layer.enabled: opacity < 1.0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                Row {
                    id: headerRow

                    width: parent.width
                    height: tableBox.headerH

                    Repeater {
                        model: root.weekDayShort

                        delegate: Rectangle {
                            width: tableBox.cellW
                            height: tableBox.headerH
                            color: Qt.alpha(Theme.fontColor, 0.03)
                            topLeftRadius: index === 0 ? Theme.px(10) : 0
                            topRightRadius: index === 6 ? Theme.px(10) : 0

                            Rectangle {
                                visible: index < 6
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Theme.px(1)
                                color: Theme.border
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: Theme.px(1)
                                color: Theme.border
                            }

                            Label {
                                anchors.centerIn: parent
                                text: modelData
                                font.pixelSize: Theme.px(12)
                                font.weight: 600
                                color: index >= 5 ? Theme.textSecondary : Theme.fontColor
                            }
                        }
                    }
                }

                Item {
                    anchors.top: headerRow.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: tableBox.rowH * 6

                    Repeater {
                        model: root.monthGridCells

                        delegate: Item {
                            id: dayCell

                            readonly property var cellData: modelData
                            readonly property int colIdx: index % 7
                            readonly property int rowIdx: Math.floor(index / 7)
                            readonly property real blRadius: (rowIdx === 5 && colIdx === 0) ? Theme.px(10) : 0
                            readonly property real brRadius: (rowIdx === 5 && colIdx === 6) ? Theme.px(10) : 0
                            readonly property int maxVisibleTasks: cellData.events.length <= 2 ? cellData.events.length : 2
                            readonly property int hiddenCount: Math.max(0, cellData.events.length - maxVisibleTasks)

                            x: colIdx * tableBox.cellW
                            y: rowIdx * tableBox.rowH
                            width: tableBox.cellW
                            height: tableBox.rowH

                            Rectangle {
                                anchors.fill: parent
                                bottomLeftRadius: dayCell.blRadius
                                bottomRightRadius: dayCell.brRadius
                                color: root.heatmapColor(dayCell.cellData.heatScore)
                            }

                            Rectangle {
                                anchors.fill: parent
                                bottomLeftRadius: dayCell.blRadius
                                bottomRightRadius: dayCell.brRadius
                                color: Theme.fontColor
                                opacity: cellArea.containsMouse && !dayDetailsDialog.opened ? 0.05 : 0.0

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: 140
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }

                            Rectangle {
                                visible: dayCell.colIdx < 6
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Theme.px(1)
                                color: Theme.border
                            }

                            Rectangle {
                                visible: dayCell.rowIdx < 5
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: Theme.px(1)
                                color: Theme.border
                            }

                            MouseArea {
                                id: cellArea

                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: !dayDetailsDialog.opened
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.selectedDate = dayCell.cellData.date;
                                    dayDetailsDialog.open();
                                }
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: Theme.px(5)
                                spacing: Theme.px(3)
                                opacity: dayCell.cellData.inCurrentMonth ? 1.0 : 0.38

                                Rectangle {
                                    implicitWidth: Theme.px(22)
                                    implicitHeight: Theme.px(19)
                                    radius: Theme.px(5)
                                    color: dayCell.cellData.isToday ? Qt.alpha(Theme.fontColor, 0.14) : "transparent"

                                    Label {
                                        anchors.centerIn: parent
                                        text: dayCell.cellData.dayNum
                                        font.pixelSize: Theme.px(11)
                                        font.weight: dayCell.cellData.isToday ? Font.Bold : 500
                                        color: Theme.fontColor
                                    }
                                }

                                Repeater {
                                    model: dayCell.maxVisibleTasks

                                    delegate: Rectangle {
                                        readonly property var ev: dayCell.cellData.events[index] || ({})

                                        Layout.fillWidth: true
                                        implicitHeight: Theme.px(16)
                                        radius: Theme.px(4)
                                        color: ev.isDone ? Qt.alpha(Theme.completed, 0.16) : (ev.isCurrent ? Qt.alpha(Theme.accent, 0.18) : Qt.alpha(Theme.fontColor, 0.07))

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: Theme.px(5)
                                            anchors.rightMargin: Theme.px(5)
                                            spacing: Theme.px(4)

                                            Rectangle {
                                                width: Theme.px(5)
                                                height: Theme.px(5)
                                                radius: width / 2
                                                color: ev.isDone ? Theme.completed : (ev.isCurrent ? Theme.accent : Theme.textSecondary)
                                            }

                                            Label {
                                                text: ev.title || ""
                                                font.pixelSize: Theme.px(10)
                                                font.weight: ev.isCurrent ? 600 : 400
                                                font.strikeout: Boolean(ev.isDone)
                                                color: ev.isDone ? Theme.textSecondary : (ev.isCurrent ? Theme.accent : Theme.fontColor)
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                        }
                                    }
                                }

                                Label {
                                    visible: dayCell.hiddenCount > 0
                                    text: "Ещё " + root.tasksPlural(dayCell.hiddenCount)
                                    font.pixelSize: Theme.px(9)
                                    font.weight: 600
                                    color: Theme.textSecondary
                                    leftPadding: Theme.px(2)
                                }

                                Item {
                                    Layout.fillHeight: true
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.px(10)
                    color: "transparent"
                    border.width: Theme.px(1)
                    border.color: Theme.border
                }
            }

            GridLayout {
                anchors.fill: parent
                columns: 4
                columnSpacing: Theme.px(10)
                rowSpacing: Theme.px(10)
                opacity: root.zoomLevel === 1 ? 1 : 0
                visible: opacity > 0
                layer.enabled: opacity < 1.0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                Repeater {
                    model: 12

                    delegate: Surface {
                        readonly property var stats: root.monthSummary(root.displayYear, index)

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 1
                        radius: Theme.px(10)
                        color: root.heatmapColor(stats.heatScore)
                        border.width: Theme.px(1)
                        border.color: mArea.containsMouse ? Theme.accent : Theme.border

                        MouseArea {
                            id: mArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.displayMonth = index;
                                root.zoomLevel = 0;
                                root.rebuildGrid();
                            }
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.px(12)
                            spacing: Theme.px(4)

                            Label {
                                text: root.monthNames[index]
                                font.pixelSize: Theme.px(15)
                                font.weight: Font.Bold
                                color: Theme.fontColor
                            }

                            Label {
                                text: stats.total > 0 ? ("Целей: " + stats.goalsCount + " • Этапов: " + stats.total) : "Нет запланированных этапов"
                                font.pixelSize: Theme.px(12)
                                color: Theme.textSecondary
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            Label {
                                visible: stats.total > 0
                                text: "Выполнено: " + stats.done + " из " + stats.total
                                font.pixelSize: Theme.px(12)
                                font.weight: 600
                                color: stats.done === stats.total ? Theme.completedText : Theme.accent
                            }
                        }
                    }
                }
            }

            GridLayout {
                anchors.fill: parent
                columns: 4
                columnSpacing: Theme.px(10)
                rowSpacing: Theme.px(10)
                opacity: root.zoomLevel === 2 ? 1 : 0
                visible: opacity > 0
                layer.enabled: opacity < 1.0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                Repeater {
                    model: 12

                    delegate: Surface {
                        readonly property int decadeStart: Math.floor(root.displayYear / 10) * 10
                        readonly property int cellYear: decadeStart - 1 + index
                        readonly property bool inDecade: index >= 1 && index <= 10
                        readonly property bool isNowYear: cellYear === Theme.currentTime.getFullYear()

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 1
                        radius: Theme.px(10)
                        color: isNowYear ? Qt.alpha(Theme.fontColor, 0.08) : Theme.surface
                        border.width: Theme.px(1)
                        border.color: yArea.containsMouse ? Theme.accent : Theme.border
                        opacity: inDecade ? 1.0 : 0.42

                        MouseArea {
                            id: yArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.displayYear = cellYear;
                                root.zoomLevel = 1;
                            }
                        }

                        Label {
                            anchors.centerIn: parent
                            text: cellYear
                            font.pixelSize: Theme.px(18)
                            font.weight: isNowYear ? Font.Bold : 600
                            color: Theme.fontColor
                        }
                    }
                }
            }
        }
    }
}
