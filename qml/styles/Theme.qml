pragma Singleton

import QtQuick

QtObject {

    readonly property color background: "#f2f0ed"
    readonly property color surface: "#ffffff"
    readonly property color accent: "#f27d63"
    readonly property color fontColor: "#1f1f1e"
    readonly property real scale: 1.0

    function px(sz) {
        return sz * scale
    }
}
