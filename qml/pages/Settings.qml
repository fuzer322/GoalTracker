import GoalTracker

AppPage {
    id: root
    title: "Настройки"
    subTitle: "Персонализация интерфейса и параметров уведомлений"

    signal openThemesRequested()

    property int defaultPageIndex: 0

    property bool autoStart: false
    property bool startInTray: false
    property int scalePercent: 100
    property bool notifications: true
    property int reminderIndex: 1

    property var saved: ({ autoStart: false, startInTray: false, scalePercent: 100, notifications: true, reminderIndex: 1 })
    property int startupScale: 100
    property bool restartRequired: false

    readonly property bool isDefault: !(defaultPageIndex !== 0 || autoStart || startInTray || scalePercent !== 100 || !notifications)
    readonly property bool hasChanges: autoStart !== saved.autoStart
                                       || startInTray !== saved.startInTray
                                       || scalePercent !== saved.scalePercent
                                       || notifications !== saved.notifications
                                       || reminderIndex !== saved.reminderIndex

    readonly property var themeTitles: ({
        "light": "Светлая", "dark": "Тёмная", "sakura": "Сакура", "cyberpunk": "Киберпанк",
        "catppuccin": "Catppuccin", "nord": "Nord", "sage": "Шалфей", "espresso": "Эспрессо"
    })

    readonly property var reminderOptions: [
        { label: "За 10 минут", minutes: 10 },
        { label: "За 30 минут", minutes: 30 },
        { label: "За 1 час", minutes: 60 },
        { label: "За 6 часов", minutes: 360 },
        { label: "За 12 часов", minutes: 720 },
        { label: "За 1 день", minutes: 1440 },
        { label: "За 2 дня", minutes: 2880 },
        { label: "За 1 неделю", minutes: 10080 },
        { label: "За 2 недели", minutes: 20160 }
    ]

    headerActions: But {
        enabled: !root.isDefault
        text: "По умолчанию"
        onClicked: {
            root.defaultPageIndex = 0
            root.autoStart = false
            root.startInTray = false
            root.scalePercent = 100
            scaleSlider.value = 100
            root.notifications = true
        }
    }

    floatingFooter: SaveBar {
        anchors.left: parent.left
        anchors.right: parent.right
        shown: root.hasChanges
        message: "Не забудьте сохранить внесённые изменения!"
        cancelText: "Сброс"
        saveText: "Сохранить"

        onCanceled: {
            root.autoStart = root.saved.autoStart
            root.startInTray = root.saved.startInTray
            root.scalePercent = root.saved.scalePercent
            scaleSlider.value = root.saved.scalePercent
            root.notifications = root.saved.notifications
            root.reminderIndex = root.saved.reminderIndex
        }

        onSaved: {
            root.saved = ({
                autoStart: root.autoStart,
                startInTray: root.startInTray,
                scalePercent: root.scalePercent,
                notifications: root.notifications,
                reminderIndex: root.reminderIndex
            })
            root.restartRequired = (root.scalePercent !== root.startupScale)
        }
    }

    SectionCard {
        Layout.fillWidth: true
        clickable: true
        onClicked: root.openThemesRequested()

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(12)

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(2)

                Label { text: "Цветовая тема"; font.pixelSize: Theme.px(15); font.weight: 600 }
                Label {
                    text: "Выбор готовой палитры или создание своей"
                    font.pixelSize: Theme.px(12)
                    color: Theme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            Row {
                spacing: Theme.px(4)
                Repeater {
                    model: [Theme.background, Theme.surface, Theme.accent]
                    delegate: Surface { width: Theme.px(14); height: Theme.px(14); radius: width / 2; color: modelData; border.width: Theme.px(1) }
                }
            }

            Label { text: root.themeTitles[Theme.currentTheme] || Theme.currentTheme; font.pixelSize: Theme.px(13); color: Theme.textSecondary }
            Label { text: "›"; font.pixelSize: Theme.px(20); color: Theme.textSecondary }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: root.width > Theme.px(760) ? 2 : 1
        columnSpacing: Theme.px(16)
        rowSpacing: Theme.px(16)

        SectionCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            title: "Запуск"
            subTitle: "Поведение при открытии и старте системы"

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.px(12)

                Label { text: "Начальная страница"; font.pixelSize: Theme.px(13); wrapMode: Text.WordWrap; Layout.fillWidth: true }
                ComboBox {
                    implicitWidth: Theme.px(145)
                    model: ["Дашборд", "Календарь", "Цели"]
                    currentIndex: root.defaultPageIndex
                    onActivated: function(idx) { root.defaultPageIndex = idx }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.px(10)

                Label { text: "Автозапуск"; font.pixelSize: Theme.px(13) }

                Switch {
                    checked: root.autoStart
                    onClicked: {
                        root.autoStart = !root.autoStart
                        if (!root.autoStart) root.startInTray = false
                    }
                }

                Item { Layout.fillWidth: true }

                Label {
                    text: "В трее"
                    font.pixelSize: Theme.px(13)
                    color: root.autoStart ? Theme.fontColor : Theme.textSecondary
                }

                Switch {
                    enabled: root.autoStart
                    checked: root.startInTray
                    onClicked: root.startInTray = !root.startInTray
                }
            }
        }

        SectionCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            title: "Напоминания о дедлайнах"
            subTitle: "Уведомления о приближающемся сроке"

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.px(12)

                Label { text: "Включить уведомления"; font.pixelSize: Theme.px(13); wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Switch { checked: root.notifications; onClicked: root.notifications = !root.notifications }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.px(12)

                Label {
                    text: "Напоминать заранее"
                    font.pixelSize: Theme.px(13)
                    color: root.notifications ? Theme.fontColor : Theme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                ComboBox {
                    enabled: root.notifications
                    model: root.reminderOptions
                    textRole: "label"
                    currentIndex: root.reminderIndex
                    onActivated: function(idx) { root.reminderIndex = idx }
                }
            }
        }
    }

    SectionCard {
        Layout.fillWidth: true
        title: "Масштаб интерфейса"
        subTitle: "Размер шрифтов и элементов управления (75% – 200%)"

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(12)

            Slider {
                id: scaleSlider
                Layout.fillWidth: true
                from: 75; to: 200; stepSize: 5
                snapMode: Slider.SnapAlways
                value: root.scalePercent
                onMoved: root.scalePercent = Math.round(value)
            }

            Surface {
                width: Theme.px(56); height: Theme.px(32); radius: Theme.px(6); border.width: Theme.px(1)
                Label { anchors.centerIn: parent; text: root.scalePercent + "%"; font.pixelSize: Theme.px(13); font.weight: 600 }
            }
        }

        RowLayout {
            Layout.fillWidth: true

            Label { text: "По умолчанию: 100%"; font.pixelSize: Theme.px(12); color: Theme.textSecondary; Layout.fillWidth: true }
            But {
                enabled: root.scalePercent !== 100
                implicitHeight: Theme.px(32)
                text: "Сбросить"
                onClicked: { root.scalePercent = 100; scaleSlider.value = 100 }
            }
        }

        Surface {
            visible: root.restartRequired
            Layout.fillWidth: true
            implicitHeight: restartRow.implicitHeight + Theme.px(16)
            radius: Theme.px(8)
            color: Theme.accentSoft
            border.width: Theme.px(1)
            border.color: Theme.accent

            RowLayout {
                id: restartRow
                anchors.fill: parent
                anchors.margins: Theme.px(10)
                spacing: Theme.px(10)

                Label { text: "Новый масштаб вступит в силу после перезапуска"; font.pixelSize: Theme.px(12); wrapMode: Text.WordWrap; Layout.fillWidth: true }
                But {
                    primary: true
                    implicitHeight: Theme.px(32)
                    text: "Перезапустить"
                    onClicked: { root.startupScale = root.scalePercent; root.restartRequired = false }
                }
            }
        }
    }
}
