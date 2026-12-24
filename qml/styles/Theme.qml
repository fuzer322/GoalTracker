pragma Singleton
import QtQuick
import GoalTracker

QtObject {
    id: root

    Component.onCompleted: SettingsManager.applySystemColorScheme(isLight)
    onIsLightChanged: SettingsManager.applySystemColorScheme(isLight)

    property string currentTheme: SettingsManager.themeName
    property ThemePresets presets: ThemePresets {}
    property int modalCount: 0
    property var currentTime: new Date()

    readonly property var allThemes: {
        var map = {};
        var builtIn = presets.list;
        for (var k in builtIn) {
            map[k] = {
                id: k,
                name: k,
                label: builtIn[k].label || k,
                background: builtIn[k].background,
                surface: builtIn[k].surface,
                accent: builtIn[k].accent,
                fontColor: builtIn[k].fontColor,
                accentText: builtIn[k].accentText,
                completed: builtIn[k].completed,
                deadline: builtIn[k].deadline,
                danger: builtIn[k].danger,
                isCustom: false
            };
        }
        var customs = SettingsManager.customThemes || [];
        for (var i = 0; i < customs.length; i++) {
            var c = customs[i];
            map[c.name] = {
                name: c.name,
                label: c.name,
                background: c.back,
                surface: c.surface,
                accent: c.accent,
                isCustom: true
            };
        }
        return map;
    }

    readonly property var colors: allThemes[currentTheme] || allThemes["light"]
    readonly property string themeLabel: colors.label || currentTheme
    readonly property color background: colors.background
    readonly property color surface: colors.surface
    readonly property color accent: colors.accent
    readonly property bool isLight: surface.hslLightness > 0.5
    readonly property color fontColor: colors.fontColor ? colors.fontColor : (isColorLight(surface, 0.55) ? "#1f1f1e" : "#f1f5f9")
    readonly property color accentText: colors.accentText ? colors.accentText : (isColorLight(accent, 0.62) ? "#1f1f1e" : "#ffffff")
    readonly property color elevated: Qt.lighter(surface, isLight ? 1.03 : 1.25)
    readonly property color border: Qt.alpha(fontColor, 0.15)
    readonly property color textSecondary: Qt.alpha(fontColor, 0.6)
    readonly property color accentSoft: Qt.alpha(accent, 0.15)
    readonly property color completed: colors.completed || "#10b981"
    readonly property color deadline: colors.deadline || "#f59e0b"
    readonly property color danger: colors.danger || "#ef4444"
    readonly property color completedText: textSafe(completed)
    readonly property color deadlineText: textSafe(deadline)
    readonly property color dangerText: textSafe(danger)
    readonly property real scale: SettingsManager.windowScale

    signal toastRequested(string message, string kind)

    onCurrentThemeChanged: {
        if (SettingsManager.themeName !== currentTheme)
            SettingsManager.themeName = currentTheme;
    }

    function isColorLight(c, t) {
        return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b > t;
    }

    function showToast(msg, kind) {
        toastRequested(msg, kind || "warning");
    }

    function textSafe(c) {
        return isLight ? Qt.darker(c, 1.3) : c;
    }

    function px(sz) {
        return sz * 1.2 * scale;
    }

    function parseDate(str) {
        if (!str)
            return null;
        var parts = str.trim().split(/[.\s:]/);
        if (parts.length < 3)
            return null;

        var isIso = parts[0].length === 4;
        var year = parseInt(isIso ? parts[0] : parts[2], 10);
        var month = parseInt(parts[1], 10);
        var day = parseInt(isIso ? parts[2] : parts[0], 10);
        var hh = parts[3] ? parseInt(parts[3], 10) : 23;
        var mm = parts[4] ? parseInt(parts[4], 10) : 59;

        var date = new Date(year, month - 1, day, hh, mm);
        return isNaN(date.getTime()) ? null : date;
    }

    function formatDate(val, toIso) {
        if (!val)
            return "";

        var isDateObj = val instanceof Date;
        var str = isDateObj ? "" : String(val).trim();
        var isInputIso = !isDateObj && str.split(/[.\s:]/)[0].length === 4;

        var d = isDateObj ? val : parseDate(str);
        if (!d || isNaN(d.getTime()))
            return str;

        var year = String(d.getFullYear());
        var month = String(d.getMonth() + 1).padStart(2, "0");
        var day = String(d.getDate()).padStart(2, "0");
        var hh = String(d.getHours()).padStart(2, "0");
        var mm = String(d.getMinutes()).padStart(2, "0");

        var outputIso = (toIso !== undefined) ? toIso : !isInputIso;
        if (isDateObj && toIso === undefined)
            outputIso = false;

        return outputIso ? (year + "." + month + "." + day + " " + hh + ":" + mm) : (day + "." + month + "." + year + " " + hh + ":" + mm);
    }

    function sortGoals(list, sortMode, sortAscending) {
        var dir = sortAscending ? 1 : -1;
        return list.slice().sort(function (a, b) {
            if (sortMode === 0) {
                var da = parseDate(a.deadline);
                var db = parseDate(b.deadline);
                return ((da ? da.getTime() : 0) - (db ? db.getTime() : 0)) * dir;
            }
            if (sortMode === 1)
                return (a.progress - b.progress) * dir;
            return a.title.localeCompare(b.title) * dir;
        });
    }

    property Timer clockTimer: Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.currentTime = new Date()
    }
}
