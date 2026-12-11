import GoalTracker

AppPage {
    id: root
    title: "Настройки"
    subTitle: "Выбор цветовой схемы оформления"

    floatingFooter: SaveBar {
        anchors.left: parent.left
        anchors.right: parent.right
        shown: true
    }

    readonly property var builtInThemeKeys: ["light", "dark", "sakura", "cyberpunk", "catppuccin", "nord", "sage", "espresso"]
    readonly property var builtInThemeTitles: ({
        "light": "Светлая",
        "dark": "Тёмная",
        "sakura": "Сакура",
        "cyberpunk": "Киберпанк",
        "catppuccin": "Catppuccin",
        "nord": "Nord",
        "sage": "Шалфей",
        "espresso": "Эспрессо"
    })

    SectionCard {
        Layout.fillWidth: true
        title: "Темы"

        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(2, Math.floor((width + columnSpacing) / (Theme.px(110) + columnSpacing)))
            columnSpacing: Theme.px(12)
            rowSpacing: Theme.px(12)

            Repeater {
                model: root.builtInThemeKeys

                delegate: ThemeCard {
                    readonly property var themeData: Theme.presets.list[modelData]
                    Layout.fillWidth: true
                    themeName: root.builtInThemeTitles[modelData] || modelData
                    previewBg: themeData.background
                    previewSurface: themeData.surface
                    previewAccent: themeData.accent
                    selected: Theme.currentTheme === modelData
                    onClicked: Theme.currentTheme = modelData
                }
            }

            ThemeCard {
                Layout.fillWidth: true
                isAddCard: true
                onClicked: console.log("Добавить тему")
            }
        }
    }
}
