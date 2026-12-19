#include "TaskModel.h"

#include "DatabaseManager.h"

TaskModel::TaskModel(QObject* parent) : QAbstractListModel(parent) {
    connect(DatabaseManager::instance(), &DatabaseManager::tasksChanged, this, [this](int changedGoalId) {
        if (changedGoalId == m_goalId) {
            refreshTasks();
        }
    });
}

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
    if (m_goalId != -1) {
        m_tasks = DatabaseManager::instance()->getTasksForGoal(m_goalId);
    } else {
        m_tasks.clear();
    }
    endResetModel();
    emit countChanged();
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
    return DatabaseManager::instance()->addTask(m_goalId, title, desc, deadline);
}

bool TaskModel::editTask(int taskId, const QString& title, const QString& desc, const QString& deadline) {
    return DatabaseManager::instance()->updateTask(taskId, title, desc, deadline);
}

bool TaskModel::removeTask(int taskId) { return DatabaseManager::instance()->deleteTask(taskId); }

int TaskModel::duplicateTask(int taskId) { return DatabaseManager::instance()->copyTask(taskId); }

bool TaskModel::toggleTaskCompleted(int taskId, bool completed) {
    return DatabaseManager::instance()->setTaskCompleted(taskId, completed);
}
