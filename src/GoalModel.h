#pragma once

#include <QAbstractListModel>
#include <QVariantList>
#include <QtQml>

class GoalModel : public QAbstractListModel {
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)

   public:
    enum GoalRoles {
        IdRole = Qt::UserRole + 1,
        TitleRole,
        DescRole,
        StartDateRole,
        DeadlineRole,
        StatusRole,
        IsArchivedRole,
        ProgressRole,
        TasksRole
    };
    Q_ENUM(GoalRoles)

    explicit GoalModel(QObject* parent = nullptr);

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    Q_INVOKABLE void refreshGoals();
    Q_INVOKABLE int addNewGoal(const QString& title, const QString& desc, const QString& deadline,
                               const QString& startDate = QString());
    Q_INVOKABLE bool removeGoal(int goalId);
    Q_INVOKABLE bool editGoal(int goalId, const QString& title, const QString& descr, const QString& deadline,
                              const QString& status, const QString& startDate);
    Q_INVOKABLE bool toggleArchive(int goalId, bool archived);
    Q_INVOKABLE int duplicateGoal(int goalId);

   signals:
    void countChanged();

   private:
    QVariantList m_goals;
};
