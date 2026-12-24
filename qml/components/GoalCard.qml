import QtQuick
import QtQuick.Layouts
import GoalTracker

SectionCard {
    id: root

    property var goalData: ({})
    property bool compactTasks: true

    title: root.goalData.title || ""
    subTitle: root.goalData.desc || ""
    clickable: true

    ProgressBar {
        goalStartDate: root.goalData.startDate || ""
        goalDeadline: root.goalData.deadline || ""
        tasks: root.goalData.tasks || []
        Layout.fillWidth: true
    }

    TaskPreview {
        tasks: root.goalData.tasks || []
        compact: root.compactTasks
        Layout.fillWidth: true
    }
}
