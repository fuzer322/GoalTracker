import QtQuick
import GoalTracker

Item {
    id: root

    property string goalDeadline: ""
    property var tasks: []

    implicitWidth: Theme.px(200)
    implicitHeight: Theme.px(28)

    property color completedColor: Theme.completed
    property color warningColor: Theme.deadline
    property color dangerColor: "#ef4444"
    property color neutralColor: Theme.border

    property var now: new Date()
    property var leftDate: root.now
    property var rightDate: root.now
    property real nowNorm: 0
    property color fillColor: root.completedColor

    function parseDate(str) {
        if (!str) return root.now;
        var parts = str.split(/[.\s]/);
        return new Date(parts[0], parts[1] - 1, parts[2], parts[3] ? parseInt(parts[3]) : 0);
    }

    function recalculate() {
        var left = root.now;
        var nextTask = null;
        var lastTask = null;
        var list = root.tasks || [];

        for (var i = 0; i < list.length; i++) {
            var d = parseDate(list[i].deadline);
            if (!list[i].isCompleted) {
                if (!nextTask || d < parseDate(nextTask.deadline)) {
                    nextTask = list[i];
                }
                if (d < left) left = d;
            }
            if (!lastTask || d > parseDate(lastTask.deadline)) {
                lastTask = list[i];
            }
        }

        root.leftDate = left;
        root.rightDate = root.goalDeadline ? parseDate(root.goalDeadline) : root.now;

        var span = root.rightDate - root.leftDate;
        root.nowNorm = span > 0 ? Math.max(0, Math.min(100, (root.now - root.leftDate) / span * 100)) : 0;

        var color = root.completedColor;
        if (nextTask) {
            var daysToNext = (parseDate(nextTask.deadline) - root.now) / (1000 * 60 * 60 * 24);
            if (daysToNext < 3) {
                color = root.warningColor;
            }
        }
        if (lastTask && root.now > parseDate(lastTask.deadline)) {
            color = root.dangerColor;
        }
        root.fillColor = color;
    }

    Component.onCompleted: recalculate()
    onTasksChanged: recalculate()
    onGoalDeadlineChanged: recalculate()

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Theme.px(6)
        radius: height / 2
        color: root.neutralColor

        Rectangle {
            width: parent.width * (root.nowNorm / 100)
            height: parent.height
            radius: height / 2
            color: root.fillColor
        }
    }

    Item {
        anchors.fill: parent
        Repeater {
            model: root.tasks
            Rectangle {
                width: Theme.px(3)
                height: Theme.px(10)
                color: modelData.isCompleted ? root.completedColor : Theme.accent
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                x: {
                    var d = root.parseDate(modelData.deadline);
                    var span = root.rightDate - root.leftDate;
                    if (span <= 0) return 0;
                    var norm = Math.max(0, Math.min(1, (d - root.leftDate) / span));
                    return norm * parent.width - width / 2;
                }
            }
        }
    }

    Surface {
        anchors.verticalCenter: parent.verticalCenter
        x: (root.nowNorm / 100) * (parent.width - width)
        width: Theme.px(14)
        height: Theme.px(14)
        radius: width / 2
        color: root.fillColor
        border.width: Theme.px(2)
        border.color: Theme.surface
    }
}
