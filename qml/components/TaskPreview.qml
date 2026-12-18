import GoalTracker

ColumnLayout {
    id: root

    property var tasks: []

    spacing: Theme.px(4)

    readonly property var summary: {
        var list = root.tasks || []
        var lastDone = null
        var activeList = []

        for (var i = 0; i < list.length; i++) {
            var itemWithNum = {
                num: i + 1,
                title: list[i].title,
                desc: list[i].desc || ""
            }
            if (list[i].isCompleted) {
                lastDone = itemWithNum
            } else {
                activeList.push(itemWithNum)
            }
        }

        return {
            lastDone: lastDone,
            current: activeList.length > 0 ? activeList[0] : null,
            next: activeList.length > 1 ? activeList[1] : null,
            remainingCount: Math.max(0, activeList.length - 2)
        }
    }

    Label {
        visible: root.summary.lastDone !== null
        Layout.fillWidth: true
        text: root.summary.lastDone
              ? "✓ " + root.summary.lastDone.num + ". " + root.summary.lastDone.title
              : ""
        font.pixelSize: Theme.px(12)
        font.strikeout: true
        color: Theme.textSecondary
        elide: Text.ElideRight
    }

    RowLayout {
        visible: root.summary.current !== null
        Layout.fillWidth: true
        spacing: Theme.px(6)

        Label {
            text: root.summary.current
                  ? root.summary.current.num + ". " + root.summary.current.title
                  : ""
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
            text: root.summary.next
                  ? root.summary.next.num + ". " + root.summary.next.title
                  : ""
            font.pixelSize: Theme.px(12)
            color: Theme.fontColor
            elide: Text.ElideRight
            Layout.maximumWidth: root.summary.next && root.summary.next.desc !== ""
                                ? root.width * 0.6
                                : root.width
        }

        Label {
            visible: root.summary.next && root.summary.next.desc !== ""
            text: root.summary.next ? "— " + root.summary.next.desc : ""
            font.pixelSize: Theme.px(12)
            color: Theme.textSecondary
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
    }

    Label {
        visible: root.summary.remainingCount > 0
        Layout.fillWidth: true
        text: "Ещё осталось задач: " + root.summary.remainingCount
        font.pixelSize: Theme.px(11)
        color: Theme.textSecondary
    }

    Label {
        visible: (root.tasks || []).length === 0
        Layout.fillWidth: true
        text: "Задачи ещё не добавлены"
        font.pixelSize: Theme.px(12)
        color: Theme.textSecondary
    }
}
