import QtQuick
import QtQuick.Controls as QQC
import GoalTracker

QQC.ScrollView {
    id: root

    property alias text: area.text
    property alias placeholderText: area.placeholderText
    property alias readOnly: area.readOnly

    implicitWidth: Theme.px(200)
    implicitHeight: Theme.px(92)
    contentWidth: availableWidth
    clip: true

    background: Surface {
        radius: Theme.px(8)
        color: Theme.elevated
        border.width: Theme.px(2)
        border.color: area.activeFocus ? Theme.accent : (area.hovered ? Theme.textSecondary : Theme.border)
    }

    QQC.TextArea {
        id: area
        width: root.availableWidth
        wrapMode: TextEdit.Wrap
        padding: Theme.px(12)

        font.pixelSize: Theme.px(13)
        color: Theme.fontColor
        placeholderTextColor: Theme.textSecondary
        selectionColor: Theme.accent
        selectedTextColor: Theme.accentText

        background: Item {}
    }
}
