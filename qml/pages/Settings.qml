import GoalTracker

AppPage {
    id: root
    title: "Настройки"
    subTitle: "Персонализация интерфейса и параметров уведомлений"

    signal openThemesRequested

    readonly property var reminderOptions: [
        {
            label: "За 10 минут",
            minutes: 10
        },
        {
            label: "За 30 минут",
            minutes: 30
        },
        {
            label: "За 1 час",
            minutes: 60
        },
        {
            label: "За 6 часов",
            minutes: 360
        },
        {
            label: "За 12 часов",
            minutes: 720
        },
        {
            label: "За 1 день",
            minutes: 1440
        },
        {
            label: "За 2 дня",
            minutes: 2880
        },
        {
            label: "За 1 неделю",
            minutes: 10080
        },
        {
            label: "За 2 недели",
            minutes: 20160
        }
    ]

    headerActions: But {
        text: "По умолчанию"
        onClicked: {
            SettingsManager.resetToDefaults();
            Theme.showToast("Настройки сброшены по умолчанию.", "info");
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

                Label {
                    text: "Цветовая тема"
                    font.pixelSize: Theme.px(15)
                    font.weight: 600
                }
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
                    delegate: Surface {
                        width: Theme.px(14)
                        height: Theme.px(14)
                        radius: width / 2
                        color: modelData
                        border.width: Theme.px(1)
                    }
                }
            }

            Label {
                text: Theme.currentTheme
                font.pixelSize: Theme.px(13)
                color: Theme.textSecondary
            }

            Label {
                text: "›"
                font.pixelSize: Theme.px(20)
                color: Theme.textSecondary
            }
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

                Label {
                    text: "Начальная страница"
                    font.pixelSize: Theme.px(13)
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                ComboBox {
                    implicitWidth: Theme.px(145)
                    model: ["Дашборд", "Календарь", "Цели"]
                    currentIndex: SettingsManager.startPage
                    onActivated: function (idx) {
                        SettingsManager.startPage = idx;
                    }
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

                Label {
                    text: "Включить уведомления"
                    font.pixelSize: Theme.px(13)
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Switch {
                    checked: SettingsManager.notifications
                    onClicked: SettingsManager.notifications = !SettingsManager.notifications
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.px(12)

                Label {
                    text: "Напоминать заранее"
                    font.pixelSize: Theme.px(13)
                    color: SettingsManager.notifications ? Theme.fontColor : Theme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                ComboBox {
                    enabled: SettingsManager.notifications
                    model: root.reminderOptions
                    textRole: "label"
                    currentIndex: SettingsManager.reminderIndex
                    onActivated: function (idx) {
                        SettingsManager.reminderIndex = idx;
                    }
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
                from: 75
                to: 200
                stepSize: 5
                snapMode: Slider.SnapAlways
                value: SettingsManager.windowScale * 100
                onMoved: {}

                onValueChanged: {
                    if (!scaleSlider.pressed) {
                        SettingsManager.windowScale = value / 100.0;
                    }
                }

                onPressedChanged: {
                    if (!scaleSlider.pressed) {
                        SettingsManager.windowScale = scaleSlider.value / 100.0;
                    }
                }
            }

            Surface {
                implicitWidth: Theme.px(64)
                implicitHeight: Theme.px(32)
                radius: Theme.px(6)
                border.width: Theme.px(1)

                Label {
                    id: scaleLabel
                    anchors.centerIn: parent
                    text: Math.round(scaleSlider.value) + "%"
                    font.pixelSize: Theme.px(13)
                    font.weight: 600
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true

            Label {
                text: "По умолчанию: 100%"
                font.pixelSize: Theme.px(12)
                color: Theme.textSecondary
                Layout.fillWidth: true
            }

            But {
                enabled: Math.abs(SettingsManager.windowScale - 1.0) > 0.001
                implicitHeight: Theme.px(32)
                text: "Сбросить"
                onClicked: {
                    SettingsManager.windowScale = 1.0;
                    scaleSlider.value = 100;
                }
            }
        }

        Surface {
            visible: false
            Layout.fillWidth: true
            implicitHeight: 0
            radius: 0
            color: "transparent"
        }
    }
}
