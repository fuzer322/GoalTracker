import QtQuick
import QtQuick.Layouts
import GoalTracker

AppPage {
    id: root
    title: "Календарь"
    subTitle: "Планирование этапов по месяцам и ближайшим 7 дням"

    property var calendarData
    signal switchToMonth
    signal taskClicked(int goalId, int taskId)

    property date weekStartDate: new Date()
    property var weekDaysList: []
    property real gridFadeOpacity: 1.0

    function resetToToday() {
        if (!root.calendarData)
            return;
        root.weekStartDate = root.calendarData.stripTime(Theme.currentTime);
        rebuildWeek();
    }

    function shiftWeek(step) {
        root.weekStartDate = new Date(root.weekStartDate.getFullYear(), root.weekStartDate.getMonth(), root.weekStartDate.getDate() + step * 7);
        rebuildWeek();
        gridPulseAnim.restart();
    }

    function rebuildWeek() {
        if (!root.calendarData)
            return;
        var today = root.calendarData.stripTime(Theme.currentTime);
        var wDays = [];
        for (var w = 0; w < 7; w++) {
            var wd = new Date(root.weekStartDate.getFullYear(), root.weekStartDate.getMonth(), root.weekStartDate.getDate() + w);
            var wKey = root.calendarData.dayKey(wd);
            var dow = (wd.getDay() + 6) % 7;
            wDays.push({
                date: wd,
                key: wKey,
                dayNum: wd.getDate(),
                monthShort: root.calendarData.monthNamesGen[wd.getMonth()].slice(0, 3),
                weekDayName: root.calendarData.weekDayShort[dow],
                isToday: root.calendarData.isSameDay(wd, today),
                events: root.calendarData.eventsByDay[wKey] || [],
                heatScore: root.calendarData.heatByDay[wKey] || 0
            });
        }
        root.weekDaysList = wDays;
    }

    readonly property var weekStats: {
        var total = 0;
        var done = 0;
        for (var i = 0; i < root.weekDaysList.length; i++) {
            var evs = root.weekDaysList[i].events;
            for (var j = 0; j < evs.length; j++) {
                total++;
                if (evs[j].isDone)
                    done++;
            }
        }
        return {
            total: total,
            done: done,
            ratio: total > 0 ? (done / total) : 0.0
        };
    }

    readonly property string headerPeriodText: {
        if (!root.calendarData || root.weekDaysList.length < 7)
            return "";
        var first = root.weekDaysList[0].date;
        var last = root.weekDaysList[6].date;
        var mGen = root.calendarData.monthNamesGen;
        if (first.getMonth() === last.getMonth()) {
            return first.getDate() + " – " + last.getDate() + " " + mGen[first.getMonth()] + " " + first.getFullYear();
        }
        return first.getDate() + " " + mGen[first.getMonth()].slice(0, 3) + ". – " + last.getDate() + " " + mGen[last.getMonth()].slice(0, 3) + ". " + last.getFullYear();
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

    Component.onCompleted: resetToToday()

    Connections {
        target: root.calendarData
        function onEventsByDayChanged() {
            root.rebuildWeek();
        }
    }

    headerActions: RowLayout {
        spacing: Theme.px(8)

        But {
            text: "Режим: 7 дней"
            onClicked: root.switchToMonth()
        }

        But {
            text: root.calendarData ? ("Сегодня, " + Theme.currentTime.getDate() + " " + root.calendarData.monthNamesGen[Theme.currentTime.getMonth()].slice(0, 3) + ".") : "Сегодня"
            onClicked: root.resetToToday()
        }
    }

    Surface {
        Layout.fillWidth: true
        implicitHeight: weekMainCol.implicitHeight + Theme.px(28)
        radius: Theme.px(10)
        color: Theme.elevated
        border.width: Theme.px(1)
        border.color: Theme.border

        ColumnLayout {
            id: weekMainCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theme.px(14)
            spacing: Theme.px(12)

            RowLayout {
                Layout.fillWidth: true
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

                    onClicked: root.shiftWeek(-1)
                }

                Surface {
                    Layout.fillWidth: true
                    implicitHeight: Theme.px(36)
                    radius: Theme.px(8)
                    color: Theme.elevated
                    border.width: Theme.px(2)
                    border.color: Theme.border

                    Label {
                        anchors.centerIn: parent
                        text: root.headerPeriodText
                        font.pixelSize: Theme.px(15)
                        font.weight: 700
                        color: Theme.fontColor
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

                    onClicked: root.shiftWeek(1)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(6)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(12)

                    Label {
                        text: "Прогресс за выбранные 7 дней"
                        font.pixelSize: Theme.px(13)
                        font.weight: 600
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Label {
                        text: root.weekStats.total > 0 ? "Выполнено " + root.weekStats.done + " из " + root.weekStats.total + " (" + Math.round(root.weekStats.ratio * 100) + "%)" : "На эти 7 дней этапов нет"
                        font.pixelSize: Theme.px(12)
                        font.weight: Font.DemiBold
                        color: root.weekStats.total > 0 && root.weekStats.done === root.weekStats.total ? Theme.completedText : Theme.textSecondary
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: Theme.px(8)
                    radius: height / 2
                    color: Theme.border

                    Rectangle {
                        width: parent.width * root.weekStats.ratio
                        height: parent.height
                        radius: height / 2
                        color: root.weekStats.total > 0 && root.weekStats.done === root.weekStats.total ? Theme.completed : Theme.accent
                        Behavior on width {
                            NumberAnimation {
                                duration: 220
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }

            Surface {
                Layout.fillWidth: true
                implicitHeight: agendaRowsCol.implicitHeight
                radius: Theme.px(10)
                color: Theme.surface
                border.width: Theme.px(1)
                border.color: Theme.border
                opacity: root.gridFadeOpacity
                layer.enabled: opacity < 1.0

                ColumnLayout {
                    id: agendaRowsCol
                    width: parent.width
                    spacing: 0

                    Repeater {
                        model: root.weekDaysList

                        delegate: Item {
                            id: agendaDayRow
                            readonly property var dayData: modelData
                            readonly property real topR: index === 0 ? Theme.px(10) : 0
                            readonly property real botR: index === 6 ? Theme.px(10) : 0
                            Layout.fillWidth: true
                            implicitHeight: Math.max(Theme.px(60), rowContentLayout.implicitHeight + Theme.px(16))

                            Rectangle {
                                anchors.fill: parent
                                topLeftRadius: agendaDayRow.topR
                                topRightRadius: agendaDayRow.topR
                                bottomLeftRadius: agendaDayRow.botR
                                bottomRightRadius: agendaDayRow.botR
                                color: root.calendarData ? root.calendarData.heatmapColor(agendaDayRow.dayData.heatScore) : "transparent"
                            }

                            Rectangle {
                                visible: index < 6
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: Theme.px(1)
                                color: Theme.border
                            }
                            RowLayout {
                                id: rowContentLayout
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.margins: Theme.px(10)
                                spacing: Theme.px(12)
                                ColumnLayout {
                                    Layout.preferredWidth: Theme.px(105)
                                    spacing: Theme.px(1)

                                    Label {
                                        text: agendaDayRow.dayData.isToday ? "Сегодня" : agendaDayRow.dayData.weekDayName
                                        font.pixelSize: Theme.px(11)
                                        font.weight: 600
                                        color: agendaDayRow.dayData.isToday ? Theme.accent : Theme.textSecondary
                                    }

                                    Label {
                                        text: agendaDayRow.dayData.dayNum + " " + agendaDayRow.dayData.monthShort + "."
                                        font.pixelSize: Theme.px(14)
                                        font.weight: Font.Bold
                                        color: Theme.fontColor
                                    }
                                }

                                Rectangle {
                                    Layout.preferredWidth: Theme.px(1)
                                    Layout.fillHeight: true
                                    Layout.minimumHeight: Theme.px(36)
                                    color: Theme.border
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.px(6)
                                    Repeater {
                                        model: agendaDayRow.dayData.events
                                        delegate: CalendarTaskCard {
                                            Layout.fillWidth: true
                                            taskEvent: modelData
                                            compact: false
                                            onClicked: root.taskClicked(modelData.goalId, modelData.taskId)
                                        }
                                    }
                                    Label {
                                        visible: agendaDayRow.dayData.events.length === 0
                                        text: "Нет запланированных этапов"
                                        font.pixelSize: Theme.px(12)
                                        color: Theme.textSecondary
                                        leftPadding: Theme.px(4)
                                    }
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
        }
    }
}
