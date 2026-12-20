import QtQuick
import QtQuick.Layouts
import GoalTracker

Dialog {
    id: root

    property string goalTitle: ""

    anchors.centerIn: Overlay.overlay
    width: Theme.px(380)
    padding: Theme.px(24)

    modal: true
    Overlay.modal: Rectangle {
        color: Qt.alpha("#000000", 0.38)
        Behavior on color {
            ColorAnimation {
                duration: 180
            }
        }
    }

    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    onAboutToShow: {
        Theme.modalCount++;
        confettiLayer.launch();
    }
    onClosed: Theme.modalCount = Math.max(0, Theme.modalCount - 1)

    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0.0
            to: 1.0
            duration: 180
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            property: "scale"
            from: 0.88
            to: 1.0
            duration: 240
            easing.type: Easing.OutBack
            easing.overshoot: 1.25
        }
    }

    exit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1.0
            to: 0.0
            duration: 140
            easing.type: Easing.InCubic
        }

        NumberAnimation {
            property: "scale"
            from: 1.0
            to: 0.95
            duration: 140
            easing.type: Easing.InCubic
        }
    }

    background: Item {
        Rectangle {
            id: outerGlow
            anchors.fill: cardSurface
            anchors.margins: -Theme.px(10)
            radius: Theme.px(20)
            color: Qt.alpha(Theme.completed, 0.16)

            SequentialAnimation on scale {
                running: root.visible
                loops: Animation.Infinite
                NumberAnimation {
                    from: 0.98
                    to: 1.03
                    duration: 1100
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    from: 1.03
                    to: 0.98
                    duration: 1100
                    easing.type: Easing.InOutSine
                }
            }
        }

        Canvas {
            id: confettiLayer
            x: -Theme.px(140)
            y: -Theme.px(140)
            width: parent.width + Theme.px(280)
            height: parent.height + Theme.px(280)

            property var particles: []
            property real progress: 0.0

            NumberAnimation {
                id: burstAnim
                target: confettiLayer
                property: "progress"
                from: 0.0
                to: 1.0
                duration: 1400
                easing.type: Easing.OutCubic
                onRunningChanged: if (!running)
                    confettiLayer.particles = []
            }

            onProgressChanged: requestPaint()

            function launch() {
                var palette = [Theme.completed, Theme.accent, Theme.deadline, "#60a5fa", "#f472b6"];
                var arr = [];
                for (var i = 0; i < 42; i++) {
                    var angle = (Math.PI * 2 * i) / 42 + (Math.random() - 0.5) * 0.25;
                    var speed = Theme.px(95 + Math.random() * 115);
                    arr.push({
                        vx: Math.cos(angle) * speed,
                        vy: Math.sin(angle) * speed - Theme.px(25),
                        size: Theme.px(4 + Math.random() * 5),
                        rot: Math.random() * Math.PI * 2,
                        vrot: (Math.random() - 0.5) * 8,
                        color: palette[i % palette.length],
                        isCircle: (i % 3 === 0)
                    });
                }
                particles = arr;
                burstAnim.restart();
            }

            onPaint: {
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                if (particles.length === 0)
                    return;
                var cx = width / 2;
                var cy = height / 2;
                var t = progress;
                var alpha = t < 0.7 ? 1.0 : Math.max(0.0, (1.0 - t) / 0.3);

                ctx.save();
                ctx.globalAlpha = alpha;

                for (var i = 0; i < particles.length; i++) {
                    var p = particles[i];
                    var px = cx + p.vx * t;
                    var py = cy + p.vy * t + Theme.px(55) * t * t;

                    ctx.save();
                    ctx.translate(px, py);
                    ctx.rotate(p.rot + p.vrot * t);
                    ctx.fillStyle = p.color;

                    if (p.isCircle) {
                        ctx.beginPath();
                        ctx.arc(0, 0, p.size * 0.5, 0, Math.PI * 2);
                        ctx.fill();
                    } else {
                        ctx.fillRect(-p.size * 0.6, -p.size * 0.35, p.size * 1.2, p.size * 0.7);
                    }
                    ctx.restore();
                }

                ctx.restore();
            }
        }

        Surface {
            id: cardSurface
            anchors.fill: parent
            radius: Theme.px(14)
            color: Theme.surface
            border.width: Theme.px(2)
            border.color: Theme.completed
        }
    }

    contentItem: ColumnLayout {
        spacing: Theme.px(14)

        Surface {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Theme.px(52)
            implicitHeight: Theme.px(52)
            radius: width / 2
            color: Qt.alpha(Theme.completed, 0.16)
            border.width: Theme.px(2)
            border.color: Theme.completed

            Label {
                anchors.centerIn: parent
                text: "✓"
                font.pixelSize: Theme.px(24)
                font.weight: Font.Bold
                color: Theme.completedText
            }
        }

        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "Цель достигнута. Отличная работа!"
            font.pixelSize: Theme.px(17)
            font.weight: Font.Bold
            wrapMode: Text.WordWrap
        }

        Label {
            visible: root.goalTitle !== ""
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "«" + root.goalTitle + "»"
            font.pixelSize: Theme.px(13)
            font.weight: 500
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
        }

        But {
            Layout.fillWidth: true
            Layout.topMargin: Theme.px(4)
            primary: true
            text: "Отлично!"
            onClicked: root.close()
        }
    }
}
