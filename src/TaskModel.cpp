#include "TaskModel.h"

#include "DatabaseManager.h"

TaskModel::TaskModel(QObject* parent) : QAbstractListModel(parent) {}

int TaskModel::rowCount(const QModelIndex& parent) const {
    if (parent.isValid()) return 0;
    return m_tasks.size();
}

QHash<int, QByteArray> TaskModel::roleNames() const {
    QHash<int, QByteArray> roles;
    roles[IdRole] = "id";
    roles[GoalIdRole] = "goalId";
    roles[TitleRole] = "title";
    roles[DescRole] = "desc";
    roles[DeadlineRole] = "deadline";
    roles[IsCompletedRole] = "isCompleted";
    roles[NotifiedRole] = "notified";
    return roles;
}

int TaskModel::goalId() const { return m_goalId; }

void TaskModel::setGoalId(int id) {
    if (m_goalId != id) {
        m_goalId = id;
        emit goalIdChanged();
        refreshTasks();
    }
}

void TaskModel::refreshTasks() {
    beginResetModel();
    if (m_goalId != -1)
        m_tasks = DatabaseManager::instance()->getTasksForGoal(m_goalId);
    else
        m_tasks.clear();
    endResetModel();
}

QVariant TaskModel::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= m_tasks.size()) {
        return QVariant();
    }

    QVariantMap task = m_tasks[index.row()].toMap();

    switch (role) {
        case IdRole:
            return task["id"];
        case GoalIdRole:
            return task["goalId"];
        case TitleRole:
            return task["title"];
        case DescRole:
            return task["desc"];
        case DeadlineRole:
            return task["deadline"];
        case IsCompletedRole:
            return task["isCompleted"];
        case NotifiedRole:
            return task["notified"];
        default:
            return QVariant();
    }
}

int TaskModel::addNewTask(const QString& title, const QString& desc, const QString& deadline) {
    if (m_goalId == -1) return -1;
    int newId = DatabaseManager::instance()->addTask(m_goalId, title, desc, deadline);
    if (newId != -1) refreshTasks();
    return newId;
}

bool TaskModel::editTask(int taskId, const QString& title, const QString& desc, const QString& deadline) {
    bool success = DatabaseManager::instance()->updateTask(taskId, title, desc, deadline);
    if (success) refreshTasks();
    return success;
}

bool TaskModel::removeTask(int taskId) {
    bool success = DatabaseManager::instance()->deleteTask(taskId);
    if (success) refreshTasks();
    return success;
}

int TaskModel::duplicateTask(int taskId) {
    int newId = DatabaseManager::instance()->copyTask(taskId);
    if (newId != -1) refreshTasks();
    return newId;
}

bool TaskModel::toggleTaskCompleted(int taskId, bool completed) {
    bool success = DatabaseManager::instance()->setTaskCompleted(taskId, completed);
    if (success) refreshTasks();
    return success;
}
