import QtQuick
import QtQuick.Layouts
import GoalTracker

RowLayout {
    id: root

    property int sortMode: 0
    property bool sortAscending: true
    property var model: ["По сроку", "По прогрессу", "По названию"]
    property real comboWidth: Theme.px(150)

    spacing: Theme.px(8)

    ComboBox {
        Layout.preferredWidth: root.comboWidth
        Layout.minimumWidth: Theme.px(110)
        model: root.model
        currentIndex: root.sortMode
        onActivated: function (idx) {
            root.sortMode = idx;
        }
    }

    But {
        implicitWidth: Theme.px(38)
        implicitHeight: Theme.px(38)
        leftPadding: 0
        rightPadding: 0

        AppIcon {
            anchors.centerIn: parent
            source: root.sortAscending ? "qrc:/GoalTracker/svg/sort-asc.svg" : "qrc:/GoalTracker/svg/sort-desc.svg"
            size: Theme.px(18)
            color: Theme.fontColor
        }

        onClicked: root.sortAscending = !root.sortAscending
    }
}
