import QtQuick
import GoalTracker

TextField {
    id: root

    property bool allowEmpty: false
    property bool hasError: false

    readonly property string maskTemplate: "ДД.ММ.ГГГГ ЧЧ:ММ"
    readonly property var parsedDate: {
        var trimmed = root.text.trim();
        if (trimmed === "")
            return null;
        var match = /^(\d{2})\.(\d{2})\.(\d{4})\s(\d{2}):(\d{2})$/.exec(trimmed);
        if (!match)
            return null;

        var d = parseInt(match[1], 10);
        var m = parseInt(match[2], 10);
        var y = parseInt(match[3], 10);
        var hh = parseInt(match[4], 10);
        var mm = parseInt(match[5], 10);

        if (m < 1 || m > 12 || d < 1 || d > 31 || hh > 23 || mm > 59 || y < 2000 || y > 2100)
            return null;
        var dt = new Date(y, m - 1, d, hh, mm, 0, 0);
        if (dt.getFullYear() !== y || dt.getMonth() !== (m - 1) || dt.getDate() !== d)
            return null;
        return dt;
    }
    readonly property bool isValid: (root.allowEmpty && root.text.trim() === "") || root.parsedDate !== null

    placeholderText: ""
    maximumLength: 16

    onTextEdited: {
        var oldCursor = cursorPosition;
        var digitsBeforeCursor = text.slice(0, oldCursor).replace(/\D/g, "").length;

        var digits = text.replace(/\D/g, "").slice(0, 12);
        var out = "";
        var newCursor = 0;
        var seenDigits = 0;

        for (var i = 0; i < digits.length; i++) {
            if (i === 2 || i === 4) {
                out += ".";
                if (seenDigits < digitsBeforeCursor)
                    newCursor++;
            } else if (i === 8) {
                out += " ";
                if (seenDigits < digitsBeforeCursor)
                    newCursor++;
            } else if (i === 10) {
                out += ":";
                if (seenDigits < digitsBeforeCursor)
                    newCursor++;
            }
            out += digits[i];
            seenDigits++;
            if (seenDigits <= digitsBeforeCursor)
                newCursor++;
        }

        if (text !== out)
            text = out;
        cursorPosition = Math.min(out.length, newCursor);
    }

    background: Surface {
        radius: Theme.px(8)
        color: Theme.elevated
        border.width: Theme.px(2)
        border.color: (!root.isValid || root.hasError) ? Theme.danger : (root.activeFocus ? Theme.accent : (root.hovered ? Theme.textSecondary : Theme.border))
    }

    Label {
        anchors.fill: parent
        leftPadding: root.leftPadding
        rightPadding: root.rightPadding
        verticalAlignment: Text.AlignVCenter
        font: root.font
        textFormat: Text.RichText
        visible: root.text.length < root.maskTemplate.length

        text: {
            var typed = root.text;
            var rest = root.maskTemplate.slice(typed.length);
            var escapedTyped = typed.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
            return "<span style='color: transparent;'>" + escapedTyped + "</span>" + "<span style='color: " + Qt.alpha(Theme.textSecondary, 0.55) + ";'>" + rest + "</span>";
        }
    }
}
