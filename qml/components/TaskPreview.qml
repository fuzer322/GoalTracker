import QtQuick
import QtQuick.Layouts
import GoalTracker

ColumnLayout {
    id: root

    property var tasks: []
    property bool compact: true

    readonly property int firstActiveIndex: {
        var list = root.tasks || [];
        for (var i = 0; i < list.length; i++) {
            if (!list[i].isCompleted)
                return i;
        }
        return -1;
    }
    readonly property var summary: {
        var list = root.tasks || [];
        var lastDone = null;
        var activeList = [];

        for (var i = 0; i < list.length; i++) {
            var itemWithNum = {
                num: i + 1,
                title: list[i].title,
                desc: list[i].desc || ""
            };
            if (list[i].isCompleted) {
                lastDone = itemWithNum;
            } else {
                activeList.push(itemWithNum);
            }
        }

        return {
            lastDone: lastDone,
            current: activeList.length > 0 ? activeList[0] : null,
            next: activeList.length > 1 ? activeList[1] : null,
            remainingCount: Math.max(0, activeList.length - 2)
        };
    }

    spacing: Theme.px(4)

    ColumnLayout {
        visible: root.compact && (root.tasks || []).length > 0
        Layout.fillWidth: true
        spacing: Theme.px(4)

        RowLayout {
            visible: root.summary.lastDone !== null
            Layout.fillWidth: true
            spacing: Theme.px(6)

            Label {
                Layout.fillWidth: true
                text: root.summary.lastDone ? root.summary.lastDone.num + ". " + root.summary.lastDone.title : ""
                font.pixelSize: Theme.px(12)
                font.strikeout: true
                color: Theme.textSecondary
                elide: Text.ElideRight
            }
        }

        RowLayout {
            visible: root.summary.current !== null
            Layout.fillWidth: true
            spacing: Theme.px(6)

            Label {
                text: root.summary.current ? root.summary.current.num + ". " + root.summary.current.title : ""
                font.pixelSize: Theme.px(12)
                font.weight: Font.Bold
                color: Theme.fontColor
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.maximumWidth: implicitWidth
            }

            Label {
                visible: root.summary.current && root.summary.current.desc !== ""
                text: root.summary.current ? "— " + root.summary.current.desc : ""
                font.pixelSize: Theme.px(12)
                color: Theme.textSecondary
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.minimumWidth: Theme.px(40)
            }
        }

        RowLayout {
            visible: root.summary.next !== null
            Layout.fillWidth: true
            spacing: Theme.px(6)

            Label {
                text: root.summary.next ? root.summary.next.num + ". " + root.summary.next.title : ""
                font.pixelSize: Theme.px(12)
                color: Theme.fontColor
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.maximumWidth: implicitWidth
            }

            Label {
                visible: root.summary.next && root.summary.next.desc !== ""
                text: root.summary.next ? "— " + root.summary.next.desc : ""
                font.pixelSize: Theme.px(12)
                color: Theme.textSecondary
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.minimumWidth: Theme.px(40)
            }
        }

        Label {
            visible: root.summary.remainingCount > 0
            Layout.fillWidth: true
            text: "Ещё осталось задач: " + root.summary.remainingCount
            font.pixelSize: Theme.px(11)
            color: Theme.textSecondary
        }
    }

    ColumnLayout {
        visible: !root.compact && (root.tasks || []).length > 0
        Layout.fillWidth: true
        spacing: Theme.px(8)

        Repeater {
            model: root.tasks

            delegate: RowLayout {
                readonly property bool isDone: Boolean(modelData.isCompleted)
                readonly property bool isCurrent: !isDone && (index === root.firstActiveIndex)

                Layout.fillWidth: true
                spacing: Theme.px(6)

                Label {
                    text: (index + 1) + ". " + modelData.title
                    font.pixelSize: Theme.px(13)
                    font.weight: isCurrent ? Font.Bold : Font.Normal
                    font.strikeout: isDone
                    color: isDone ? Theme.textSecondary : Theme.fontColor
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.maximumWidth: implicitWidth
                }

                Label {
                    visible: (modelData.desc || "") !== ""
                    text: "— " + modelData.desc
                    font.pixelSize: Theme.px(12)
                    font.strikeout: isDone
                    color: Theme.textSecondary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.minimumWidth: Theme.px(40)
                }

                Item {
                    Layout.fillWidth: true
                }

                Label {
                    visible: (modelData.deadline || "") !== ""
                    text: Theme.formatDate(modelData.deadline)
                    font.pixelSize: Theme.px(12)
                    font.weight: isCurrent ? Font.DemiBold : Font.Normal
                    color: isDone ? Theme.textSecondary : (isCurrent ? Theme.accent : Theme.textSecondary)
                }
            }
        }
    }

    Label {
        visible: (root.tasks || []).length === 0
        Layout.fillWidth: true
        text: "Задачи ещё не добавлены"
        font.pixelSize: Theme.px(12)
        color: Theme.textSecondary
    }
}
