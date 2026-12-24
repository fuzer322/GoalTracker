import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import GoalTracker

AppPage {
    id: root

    readonly property var builtInThemeKeys: ["light", "dark", "sakura", "cyberpunk", "catppuccin", "nord", "sage", "espresso"]

    property var themeItemsList: []
    property string editingThemeName: ""
    property string draftName: ""
    property string draftBack: "#1e2024"
    property string draftSurface: "#282b30"
    property string draftAccent: "#5ba4cf"

    signal backRequested

    title: "Цветовая тема"
    subTitle: "Выбор готовой палитры или создание своей"

    Component.onCompleted: rebuildThemeItems()

    function rebuildThemeItems() {
        var items = [];
        for (var i = 0; i < builtInThemeKeys.length; i++) {
            var key = builtInThemeKeys[i];
            var p = Theme.presets.list[key];
            items.push({
                name: key,
                background: p.background,
                surface: p.surface,
                accent: p.accent,
                isCustom: false
            });
        }
        var customs = SettingsManager.customThemes || [];
        for (var j = 0; j < customs.length; j++) {
            var c = customs[j];
            items.push({
                name: c.name,
                background: c.back,
                surface: c.surface,
                accent: c.accent,
                isCustom: true
            });
        }
        root.themeItemsList = items;
    }

    function openCreateDialog() {
        root.editingThemeName = "";
        root.draftName = "";
        root.draftBack = String(Theme.background);
        root.draftSurface = String(Theme.surface);
        root.draftAccent = String(Theme.accent);
        themeEditorDialog.open();
    }

    function openEditDialog(itemData) {
        root.editingThemeName = itemData.name;
        root.draftName = itemData.name;
        root.draftBack = itemData.background;
        root.draftSurface = itemData.surface;
        root.draftAccent = itemData.accent;
        themeEditorDialog.open();
    }

    Connections {
        target: SettingsManager

        function onCustomThemesChanged() {
            root.rebuildThemeItems();
        }
    }

    headerActions: RowLayout {
        spacing: Theme.px(8)

        But {
            text: "Папка тем"
            onClicked: SettingsManager.openThemesFolder()
        }

        But {
            implicitWidth: backRow.implicitWidth + leftPadding + rightPadding

            RowLayout {
                id: backRow

                anchors.centerIn: parent
                spacing: Theme.px(6)

                AppIcon {
                    source: "qrc:/GoalTracker/svg/chevron-down.svg"
                    size: Theme.px(14)
                    rotation: 90
                    color: Theme.fontColor
                }

                Label {
                    text: "Назад"
                    font.pixelSize: Theme.px(14)
                    font.weight: 500
                    color: Theme.fontColor
                }
            }

            onClicked: root.backRequested()
        }
    }

    QQC.Dialog {
        id: themeEditorDialog

        property bool modalCounted: false

        anchors.centerIn: QQC.Overlay.overlay
        width: Math.min(root.width - Theme.px(32), Theme.px(440))
        padding: Theme.px(20)
        modal: true
        focus: true
        closePolicy: QQC.Popup.CloseOnEscape | QQC.Popup.CloseOnPressOutside

        onAboutToShow: {
            if (!modalCounted) {
                modalCounted = true;
                Theme.modalCount++;
            }
        }

        onAboutToHide: {
            if (modalCounted) {
                modalCounted = false;
                Theme.modalCount = Math.max(0, Theme.modalCount - 1);
            }
        }

        QQC.Overlay.modal: Rectangle {
            color: Qt.alpha("#000000", 0.32)

            Behavior on color {
                ColorAnimation {
                    duration: 180
                }
            }
        }

        enter: Transition {
            NumberAnimation {
                property: "opacity"
                from: 0.0
                to: 1.0
                duration: 160
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                property: "scale"
                from: 0.94
                to: 1.0
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        exit: Transition {
            NumberAnimation {
                property: "opacity"
                from: 1.0
                to: 0.0
                duration: 130
                easing.type: Easing.InCubic
            }

            NumberAnimation {
                property: "scale"
                from: 1.0
                to: 0.96
                duration: 130
                easing.type: Easing.InCubic
            }
        }

        background: Surface {
            radius: Theme.px(12)
            color: Theme.surface
            border.width: Theme.px(2)
            border.color: Theme.border
        }

        contentItem: ColumnLayout {
            width: themeEditorDialog.availableWidth
            spacing: Theme.px(12)

            Label {
                text: root.editingThemeName === "" ? "Новая тема" : "Редактирование темы"
                font.pixelSize: Theme.px(16)
                font.weight: Font.Bold
                Layout.fillWidth: true
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(4)

                Label {
                    text: "Название темы *"
                    font.pixelSize: Theme.px(12)
                    font.weight: 600
                    color: Theme.textSecondary
                }

                TextField {
                    Layout.fillWidth: true
                    placeholderText: "Например: Midnight Ocean"
                    text: root.draftName
                    onTextEdited: root.draftName = text
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 3
                columnSpacing: Theme.px(10)

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.px(4)

                    Label {
                        text: "Фон (back)"
                        font.pixelSize: Theme.px(11)
                        font.weight: 600
                        color: Theme.textSecondary
                    }

                    HexColorField {
                        id: backHexField

                        Layout.fillWidth: true
                        hexValue: root.draftBack
                        onHexValueChanged: root.draftBack = hexValue
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.px(4)

                    Label {
                        text: "Карточки (surface)"
                        font.pixelSize: Theme.px(11)
                        font.weight: 600
                        color: Theme.textSecondary
                    }

                    HexColorField {
                        id: surfaceHexField

                        Layout.fillWidth: true
                        hexValue: root.draftSurface
                        onHexValueChanged: root.draftSurface = hexValue
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.px(4)

                    Label {
                        text: "Акцент (accent)"
                        font.pixelSize: Theme.px(11)
                        font.weight: 600
                        color: Theme.textSecondary
                    }

                    HexColorField {
                        id: accentHexField

                        Layout.fillWidth: true
                        hexValue: root.draftAccent
                        onHexValueChanged: root.draftAccent = hexValue
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(4)

                Label {
                    text: "Предпросмотр"
                    font.pixelSize: Theme.px(12)
                    font.weight: 600
                    color: Theme.textSecondary
                }

                ThemeCard {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: Theme.px(160)
                    previewOnly: true
                    themeName: root.draftName.trim().length > 0 ? root.draftName.trim() : "Моя тема"
                    previewBg: backHexField.parsedColor
                    previewSurface: surfaceHexField.parsedColor
                    previewAccent: accentHexField.parsedColor
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Theme.px(4)
                spacing: Theme.px(8)

                Item {
                    Layout.fillWidth: true
                }

                But {
                    text: "Отмена"
                    onClicked: themeEditorDialog.close()
                }

                But {
                    primary: true
                    text: "Сохранить"
                    enabled: root.draftName.trim().length > 0 && backHexField.isValidHex && surfaceHexField.isValidHex && accentHexField.isValidHex
                    onClicked: {
                        var finalName = root.draftName.trim();
                        var ok = SettingsManager.saveCustomTheme(root.editingThemeName, finalName, backHexField.text, surfaceHexField.text, accentHexField.text);
                        if (!ok) {
                            Theme.showToast("Тема с таким названием уже существует или имя недопустимо.", "warning");
                            return;
                        }
                        Theme.currentTheme = finalName;
                        themeEditorDialog.close();
                        Theme.showToast("Тема «" + finalName + "» сохранена.", "success");
                    }
                }
            }
        }
    }

    SectionCard {
        Layout.fillWidth: true
        title: "Доступные темы"

        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(2, Math.floor((width + columnSpacing) / (Theme.px(110) + columnSpacing)))
            columnSpacing: Theme.px(12)
            rowSpacing: Theme.px(12)

            Repeater {
                model: root.themeItemsList

                delegate: ThemeCard {
                    Layout.fillWidth: true
                    themeName: modelData.name
                    previewBg: modelData.background
                    previewSurface: modelData.surface
                    previewAccent: modelData.accent
                    isCustom: modelData.isCustom
                    selected: Theme.currentTheme === modelData.name
                    onClicked: Theme.currentTheme = modelData.name
                    onEditClicked: root.openEditDialog(modelData)
                    onDeleteClicked: {
                        var delName = modelData.name;
                        SettingsManager.removeCustomTheme(delName);
                        Theme.currentTheme = SettingsManager.themeName;
                        Theme.showToast("Тема «" + delName + "» удалена.", "info");
                    }
                }
            }

            ThemeCard {
                Layout.fillWidth: true
                isAddCard: true
                onClicked: root.openCreateDialog()
            }
        }
    }
}
