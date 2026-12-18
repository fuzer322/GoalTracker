import GoalTracker

AppPage {
    id: root
    title: "Цели"
    subTitle: "Управление целями, прогрессом и задачами"

    headerActions: RowLayout {
        spacing: Theme.px(8)
        But {
            text: "+ Создать цель"
            primary: true
            onClicked: {
                goalModel.addNewGoal("Тестовая цель", "Проверка бэкенда", "2026.12.31 18")
            }
        }
    }

    GoalModel {
        id: goalModel
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.px(12)

        Label {
            text: "Список целей (" + goalModel.count + ")"
            font.pixelSize: Theme.px(16)
            font.weight: Font.Bold
        }

        // Адаптивная сетка карточек целей
        GridLayout {
            Layout.fillWidth: true
            // Если ширина страницы > 600px, делаем 2 колонки, иначе 1
            columns: root.width > Theme.px(600) ? 2 : 1
            rowSpacing: Theme.px(12)
            columnSpacing: Theme.px(12)

            Repeater {
                model: goalModel

                delegate: SectionCard {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.px(140) // Базовый размер прямоугольника под твою доработку
                    title: model.title
                    subTitle: model.desc + " • Дедлайн: " + model.deadline
                    clickable: true

                    onClicked: {
                        // Клик по цели для открытия правой панели
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.px(6)

                        Item { Layout.fillHeight: true } // Прижимаем шкалу к низу карточки

                        Rectangle {
                            Layout.fillWidth: true
                            height: Theme.px(8)
                            radius: height / 2
                            color: Theme.border

                            Rectangle {
                                width: parent.width * (model.progress / 100.0)
                                height: parent.height
                                radius: parent.radius
                                color: model.progress < 20 ? "#e07a5f" : (model.progress > 80 ? "#81b29a" : Theme.accent)
                            }
                        }

                        Label {
                            text: "Прогресс: " + model.progress + "% | Статус: " + model.status
                            font.pixelSize: Theme.px(11)
                            color: Theme.textSecondary
                        }
                    }
                }
            }
        }
    }
}
