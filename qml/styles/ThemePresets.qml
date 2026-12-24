import QtQuick

QtObject {
    id: root

    readonly property var list: ({
            "light": {
                "background": "#efeae4",
                "surface": "#faf8f5",
                "accent": "#e07a5f"
            },
            "dark": {
                "background": "#1e2024",
                "surface": "#282b30",
                "accent": "#5ba4cf"
            },
            "sakura": {
                "background": "#fceef0",
                "surface": "#fffafa",
                "accent": "#e15b7c"
            },
            "cyberpunk": {
                "background": "#13111c",
                "surface": "#1e1b2e",
                "accent": "#ff2a85"
            },
            "catppuccin": {
                "background": "#1e1e2e",
                "surface": "#313244",
                "accent": "#cba6f7"
            },
            "nord": {
                "background": "#242933",
                "surface": "#2e3440",
                "accent": "#88c0d0"
            },
            "sage": {
                "background": "#eaf0ec",
                "surface": "#f8faf9",
                "accent": "#10b981"
            },
            "espresso": {
                "background": "#1c1917",
                "surface": "#292524",
                "accent": "#f59e0b"
            }
        })
}
