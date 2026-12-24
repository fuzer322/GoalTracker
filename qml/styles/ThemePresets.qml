import QtQuick

QtObject {
    id: root

    readonly property var order: ["light", "dark", "sakura", "sage", "sand", "orange", "nord", "forest", "catppuccin", "espresso", "cyberpunk"]

    readonly property var list: ({
            "light": {
                "label": "Светлая",
                "background": "#d8dfe6",
                "surface": "#e6ecf2",
                "accent": "#3b6e9c"
            },
            "dark": {
                "label": "Тёмная",
                "background": "#1e2024",
                "surface": "#282b30",
                "accent": "#5ba4cf"
            },
            "sakura": {
                "label": "Сакура",
                "background": "#fceef0",
                "surface": "#fffafa",
                "accent": "#e15b7c"
            },
            "sage": {
                "label": "Шалфей",
                "background": "#eaf0ec",
                "surface": "#f8faf9",
                "accent": "#10b981"
            },
            "sand": {
                "label": "Песочная",
                "background": "#dfd8ce",
                "surface": "#ebe5dc",
                "accent": "#b5653b"
            },
            "orange": {
                "label": "Апельсин",
                "background": "#efeae4",
                "surface": "#faf8f5",
                "accent": "#e07a5f"
            },
            "nord": {
                "label": "Норд",
                "background": "#242933",
                "surface": "#2e3440",
                "accent": "#88c0d0"
            },
            "forest": {
                "label": "Хвоя",
                "background": "#151d19",
                "surface": "#1f2b25",
                "accent": "#4ea878"
            },
            "catppuccin": {
                "label": "Капучино",
                "background": "#1e1e2e",
                "surface": "#313244",
                "accent": "#cba6f7"
            },
            "espresso": {
                "label": "Эспрессо",
                "background": "#1c1917",
                "surface": "#292524",
                "accent": "#f59e0b"
            },
            "cyberpunk": {
                "label": "Киберпанк",
                "background": "#13111c",
                "surface": "#1e1b2e",
                "accent": "#ff2a85"
            }
        })
}
