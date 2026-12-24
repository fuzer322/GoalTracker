#include "GoalModel.h"

#include "DatabaseManager.h"

GoalModel::GoalModel(QObject* parent) : QAbstractListModel(parent) {
    DatabaseManager* db = DatabaseManager::instance();
    connect(db, &DatabaseManager::goalsChanged, this, &GoalModel::refreshGoals);
    connect(db, &DatabaseManager::tasksChanged, this, &GoalModel::refreshGoals);

    refreshGoals();
}

int GoalModel::rowCount(const QModelIndex& parent) const {
    if (parent.isValid()) return 0;
    return m_goals.size();
}

QHash<int, QByteArray> GoalModel::roleNames() const {
    QHash<int, QByteArray> roles;
    roles[IdRole] = "id";
    roles[TitleRole] = "title";
    roles[DescRole] = "desc";
    roles[StartDateRole] = "startDate";
    roles[DeadlineRole] = "deadline";
    roles[StatusRole] = "status";
    roles[IsArchivedRole] = "isArchived";
    roles[ProgressRole] = "progress";
    roles[TasksRole] = "tasks";
    return roles;
}

void GoalModel::refreshGoals() {
    beginResetModel();
    m_goals = DatabaseManager::instance()->getAllGoals();
    endResetModel();
    emit countChanged();
}

QVariant GoalModel::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= m_goals.size()) {
        return QVariant();
    }

    const QVariantMap goal = m_goals[index.row()].toMap();

    switch (role) {
        case IdRole:
            return goal.value("id");
        case TitleRole:
            return goal.value("title");
        case DescRole:
            return goal.value("desc");
        case StartDateRole:
            return goal.value("startDate");
        case DeadlineRole:
            return goal.value("deadline");
        case StatusRole:
            return goal.value("status");
        case IsArchivedRole:
            return goal.value("isArchived");
        case ProgressRole:
            return goal.value("progress");
        case TasksRole:
            return goal.value("tasks");
        default:
            return QVariant();
    }
}

int GoalModel::addNewGoal(const QString& title, const QString& desc, const QString& deadline,
                          const QString& startDate) {
    return DatabaseManager::instance()->addGoal(title, desc, deadline, startDate);
}

bool GoalModel::removeGoal(int goalId) { return DatabaseManager::instance()->deleteGoal(goalId); }

bool GoalModel::editGoal(int goalId, const QString& title, const QString& desc, const QString& deadline,
                         const QString& status, const QString& startDate) {
    return DatabaseManager::instance()->updateGoal(goalId, title, desc, deadline, status, startDate);
}

bool GoalModel::toggleArchive(int goalId, bool archived) {
    return DatabaseManager::instance()->setGoalArchived(goalId, archived);
}

int GoalModel::duplicateGoal(int goalId) { return DatabaseManager::instance()->copyGoal(goalId); }
