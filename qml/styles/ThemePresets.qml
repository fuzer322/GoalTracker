import QtQuick

QtObject {
    readonly property QtObject light: QtObject {
        readonly property color background: "#ffffff"
        readonly property color surface: "#f2f0ed"
        readonly property color accent: "#e85d3f"
        readonly property color fontColor: "#1f1f1e"
    }

    readonly property QtObject dark: QtObject {
        readonly property color background: "#202020"
        readonly property color surface: "#17181a"
        readonly property color accent: "#38bdf8"
        readonly property color fontColor: "#f1f5f9"
    }
}
