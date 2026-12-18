import GoalTracker

Item {
    id: root
    
    property int selectedGoalId: -1

    GoalModel {
        id: goalModel
    }

    onWidthChanged: {
        if (width > 0 && right && left) {
            let maxAllowed = width - left.Layout.minimumWidth - Theme.px(8) - Theme.px(16)
            if (right.Layout.preferredWidth > maxAllowed) {
                right.Layout.preferredWidth = Math.max(right.Layout.minimumWidth, Math.round(maxAllowed))
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: Theme.px(8)

        AppPage {
            id: left
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: Theme.px(320)
            title: "Цели"
            subTitle: "Управление целями, прогрессом и задачами"

            headerActions: RowLayout {
                spacing: Theme.px(8)
                But {
                    text: "+ Создать цель"
                    primary: true
                    onClicked: {
                        goalModel.addNewGoal("Новая цель", "Описание", "2026.12.31")
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(12)

                Label {
                    text: "Список целей (" + goalModel.count + ")"
                    font.pixelSize: Theme.px(16)
                    font.weight: Font.Bold
                }

                GridLayout {
                    id: goalsGrid
                    Layout.fillWidth: true
                    columns: parent.width > Theme.px(500) ? 2 : 1
                    rowSpacing: Theme.px(12)
                    columnSpacing: Theme.px(12)

                    Repeater {
                        model: goalModel

                        delegate: SectionCard {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            title: model.title
                            subTitle: model.desc
                            clickable: true

                            ProgressBar {
                                goalStartDate: model.startDate
                                goalDeadline: model.deadline
                                tasks: model.tasks
                                Layout.fillWidth: true
                            }

                            TaskPreview {
                                tasks: model.tasks
                                Layout.fillWidth: true
                            }

                            onClicked: {
                                root.selectedGoalId = model.id
                            }
                        }
                    }
                }
            }
        }

        GoalsDivider {
            panel: right
            leftPanel: left
            windowRef: root
        }

        AppPage {
            id: right
            Layout.preferredWidth: Theme.px(380)
            Layout.minimumWidth: Theme.px(300)
            Layout.maximumWidth: Theme.px(400)
            Layout.fillHeight: true
            title: root.selectedGoalId === -1 ? "Редактор" : "Цель #" + root.selectedGoalId
            subTitle: root.selectedGoalId === -1 ? "Выберите цель для управления" : "Настройка и список задач"
            clip: true

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(16)

                Label {
                    text: root.selectedGoalId === -1 
                          ? "Нажмите на любую цель слева,\nчтобы открыть её редактор и задачи." 
                          : "Здесь будет содержимое выбранной цели."
                    color: Theme.textSecondary
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}
