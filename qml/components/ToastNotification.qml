import QtQuick
import QtQuick.Layouts
import GoalTracker

Surface {
    id: root

    property string message: ""
    property string kind: "warning"
    property bool shown: false
    property real timeLeftRatio: 1.0

    readonly property color accentColor: kind === "success" ? Theme.completed : (kind === "info" ? Theme.accent : Theme.deadline)
    readonly property color textAccentColor: Theme.textSafe(accentColor)

    width: Math.min(parent ? parent.width - Theme.px(32) : Theme.px(460), Math.max(Theme.px(260), rowLayout.implicitWidth + Theme.px(28)))
    height: rowLayout.implicitHeight + Theme.px(22)
    radius: Theme.px(12)
    color: Theme.elevated
    border.width: Theme.px(1)
    border.color: Theme.border
    clip: true
    opacity: root.shown ? 1.0 : 0.0
    visible: opacity > 0.01

    transform: Translate {
        y: root.shown ? 0 : Theme.px(28)

        Behavior on y {
            NumberAnimation {
                duration: 240
                easing.type: Easing.OutBack
                easing.overshoot: 1.1
            }
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    function show(msg, msgKind) {
        lifeAnim.stop();
        root.message = msg;
        root.kind = msgKind || "warning";
        root.timeLeftRatio = 1.0;
        root.shown = true;
        lifeAnim.restart();
    }

    function hide() {
        lifeAnim.stop();
        root.shown = false;
    }

    NumberAnimation {
        id: lifeAnim

        target: root
        property: "timeLeftRatio"
        from: 1.0
        to: 0.0
        duration: 3500
        onFinished: root.shown = false
    }

    Connections {
        target: Theme

        function onToastRequested(msg, msgKind) {
            root.show(msg, msgKind);
        }
    }

    RowLayout {
        id: rowLayout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Theme.px(14)
        anchors.rightMargin: Theme.px(10)
        anchors.topMargin: Theme.px(9)
        spacing: Theme.px(10)

        AppIcon {
            source: root.kind === "success" ? "qrc:/GoalTracker/svg/check.svg" : (root.kind === "info" ? "qrc:/GoalTracker/svg/info.svg" : "qrc:/GoalTracker/svg/warn.svg")
            size: Theme.px(16)
            color: root.textAccentColor
        }

        Label {
            text: root.message
            font.pixelSize: Theme.px(13)
            font.weight: 500
            color: Theme.fontColor
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            Layout.maximumWidth: Theme.px(420)
        }

        But {
            implicitWidth: Theme.px(28)
            implicitHeight: Theme.px(26)
            leftPadding: 0
            rightPadding: 0

            AppIcon {
                anchors.centerIn: parent
                source: "qrc:/GoalTracker/svg/plus.svg"
                size: Theme.px(14)
                color: Theme.textSecondary
                rotation: 45
            }

            onClicked: root.hide()
        }
    }

    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: Theme.px(12)
        anchors.rightMargin: Theme.px(12)
        anchors.bottomMargin: Theme.px(5)
        height: Theme.px(3)
        clip: true

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: parent.width * root.timeLeftRatio
            radius: height / 2
            color: root.accentColor
        }
    }
}
