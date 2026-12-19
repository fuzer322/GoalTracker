#pragma once

#include <QAbstractListModel>
#include <QVariantList>
#include <QtQml>

class TaskModel : public QAbstractListModel {
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(int goalId READ goalId WRITE setGoalId NOTIFY goalIdChanged)
    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)

   public:
    enum TaskRoles {
        IdRole = Qt::UserRole + 1,
        GoalIdRole,
        TitleRole,
        DescRole,
        DeadlineRole,
        IsCompletedRole,
        NotifiedRole
    };
    Q_ENUM(TaskRoles)

    explicit TaskModel(QObject* parent = nullptr);

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    int goalId() const;
    Q_INVOKABLE void setGoalId(int id);

    Q_INVOKABLE void refreshTasks();
    Q_INVOKABLE int addNewTask(const QString& title, const QString& desc, const QString& deadline);
    Q_INVOKABLE bool editTask(int taskId, const QString& title, const QString& desc, const QString& deadline);
    Q_INVOKABLE bool removeTask(int taskId);
    Q_INVOKABLE int duplicateTask(int taskId);
    Q_INVOKABLE bool toggleTaskCompleted(int taskId, bool completed);

   signals:
    void goalIdChanged();
    void countChanged();

   private:
    int m_goalId = -1;
    QVariantList m_tasks;
};
