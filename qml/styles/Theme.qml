pragma Singleton
import GoalTracker

QtObject {
    id: root

    property string currentTheme: SettingsManager.themeName

    onCurrentThemeChanged: {
        if (SettingsManager.themeName !== currentTheme) {
            SettingsManager.themeName = currentTheme
        }
    }

    property ThemePresets presets: ThemePresets {}
    readonly property var colors: presets.list[currentTheme] || presets.list["light"]

    readonly property color background: colors.background
    readonly property color surface:    colors.surface
    readonly property color accent:     colors.accent

    readonly property bool isLight: surface.hslLightness > 0.5

    readonly property color fontColor: colors.fontColor
                                       ? colors.fontColor
                                       : (0.299 * surface.r + 0.587 * surface.g + 0.114 * surface.b > 0.55 ? "#1f1f1e" : "#f1f5f9")
    readonly property color accentText: colors.accentText
                                        ? colors.accentText
                                        : (0.299 * accent.r + 0.587 * accent.g + 0.114 * accent.b > 0.62 ? "#1f1f1e" : "#ffffff")

    readonly property color elevated:       Qt.lighter(surface, isLight ? 1.03 : 1.25)
    readonly property color border:         Qt.alpha(fontColor, 0.15)
    readonly property color textSecondary:  Qt.alpha(fontColor, 0.6)
    readonly property color accentSoft:     Qt.alpha(accent, 0.15)

    // Цвета статусов для полос, графиков и индикаторов
    readonly property color completed: colors.completed || "#10b981"
    readonly property color deadline:  colors.deadline  || "#f59e0b"
    readonly property color danger:    colors.danger    || "#ef4444"

    // Контрастные версии статусов для текста (автоматически затемняются на светлых темах)
    readonly property color completedText: textSafe(completed)
    readonly property color deadlineText:  textSafe(deadline)
    readonly property color dangerText:    textSafe(danger)

    function textSafe(c) {
        return isLight ? Qt.darker(c, 1.3) : c
    }

    readonly property real scale: SettingsManager.windowScale
    function px(sz) {
        return sz * scale
    }
}
