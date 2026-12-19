#include "GoalModel.h"

#include "DatabaseManager.h"

GoalModel::GoalModel(QObject* parent) : QAbstractListModel(parent) { refreshGoals(); }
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

    QVariantMap goal = m_goals[index.row()].toMap();

    switch (role) {
        case IdRole:
            return goal["id"];
        case TitleRole:
            return goal["title"];
        case DescRole:
            return goal["desc"];
        case StartDateRole:
            return goal["startDate"];
        case DeadlineRole:
            return goal["deadline"];
        case StatusRole:
            return goal["status"];
        case IsArchivedRole:
            return goal["isArchived"];
        case ProgressRole:
            return goal["progress"];
        case TasksRole:
            return goal["tasks"];
        default:
            return QVariant();
    }
}

int GoalModel::addNewGoal(const QString& title, const QString& desc, const QString& deadline,
                          const QString& startDate) {
    int newId = DatabaseManager::instance()->addGoal(title, desc, deadline, startDate);
    if (newId != -1) refreshGoals();
    return newId;
}

bool GoalModel::removeGoal(int goalId) {
    bool success = DatabaseManager::instance()->deleteGoal(goalId);
    if (success) refreshGoals();
    return success;
}

bool GoalModel::editGoal(int goalId, const QString& title, const QString& desc, const QString& deadline,
                         const QString& status, const QString& startDate) {
    bool success = DatabaseManager::instance()->updateGoal(goalId, title, desc, deadline, status, startDate);
    if (success) refreshGoals();
    return success;
}

bool GoalModel::toggleArchive(int goalId, bool archived) {
    bool success = DatabaseManager::instance()->setGoalArchived(goalId, archived);
    if (success) refreshGoals();
    return success;
}

int GoalModel::duplicateGoal(int goalId) {
    int newId = DatabaseManager::instance()->copyGoal(goalId);
    if (newId != -1) refreshGoals();
    return newId;
}