import QtQuick
import GoalTracker

TextField {
    id: root

    property string hexValue: "#3b82f6"
    readonly property bool isValidHex: /^#[0-9a-fA-F]{6}$/.test(text)
    readonly property color parsedColor: isValidHex ? Qt.color(text) : Qt.color("#000000")

    maximumLength: 7
    rightPadding: Theme.px(36)
    font.family: "monospace"
    font.pixelSize: Theme.px(13)
    font.weight: 600

    Component.onCompleted: text = normalizeHex(hexValue)

    function normalizeHex(val) {
        var clean = String(val || "").replace(/[^0-9a-fA-F]/g, "").slice(0, 6).toUpperCase();
        return "#" + clean;
    }

    onHexValueChanged: {
        var norm = normalizeHex(hexValue);
        if (text !== norm && !activeFocus) {
            text = norm;
        }
    }

    background: Surface {
        radius: Theme.px(8)
        color: Theme.elevated
        border.width: Theme.px(2)
        border.color: !root.isValidHex ? Theme.danger : (root.activeFocus ? Theme.accent : (root.hovered ? Theme.textSecondary : Theme.border))
    }

    Label {
        anchors.fill: parent
        leftPadding: root.leftPadding
        rightPadding: root.rightPadding
        verticalAlignment: Text.AlignVCenter
        font: root.font
        textFormat: Text.RichText
        visible: root.text.length < 7

        text: {
            var rest = "#RRGGBB".slice(root.text.length);
            var escaped = root.text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
            return "<span style='color: transparent;'>" + escaped + "</span>" + "<span style='color: " + Qt.alpha(Theme.textSecondary, 0.5) + ";'>" + rest + "</span>";
        }
    }

    // Квадрат предпросмотра цвета справа внутри поля
    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: Theme.px(8)
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.px(20)
        height: Theme.px(20)
        radius: Theme.px(5)
        color: root.isValidHex ? root.parsedColor : "transparent"
        border.width: Theme.px(1)
        border.color: Theme.border
    }

    onTextEdited: {
        var oldPos = cursorPosition;
        var rawBefore = text.slice(0, oldPos).replace(/[^0-9a-fA-F]/g, "").length;
        var norm = normalizeHex(text);
        if (text !== norm) {
            text = norm;
        }
        cursorPosition = Math.min(norm.length, 1 + rawBefore);
        if (root.isValidHex) {
            root.hexValue = norm.toLowerCase();
        }
    }
}
