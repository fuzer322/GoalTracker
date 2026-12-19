#include "DatabaseManager.h"

#include <QDate>
#include <QDir>
#include <QStandardPaths>

DatabaseManager::DatabaseManager(QObject* parent) : QObject(parent) {}

DatabaseManager::~DatabaseManager() {
    if (m_db.isOpen()) m_db.close();
}

QString DatabaseManager::getDatabasePath() const {
    QString dirPath = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir dir(dirPath);
    if (!dir.exists()) dir.mkpath(".");
    return dir.filePath("goaltracker.db");
}

bool DatabaseManager::initDatabase() {
    if (m_db.isOpen()) return true;

    m_db = QSqlDatabase::addDatabase("QSQLITE");
    m_db.setDatabaseName(getDatabasePath());

    if (!m_db.open()) return false;

    QSqlQuery pragmaQuery(m_db);
    pragmaQuery.exec("PRAGMA foreign_keys = ON;");

    createTables();
    return true;
}

void DatabaseManager::createTables() {
    QSqlQuery query(m_db);

    query.exec(
        "CREATE TABLE IF NOT EXISTS goals ("
        "id INTEGER PRIMARY KEY AUTOINCREMENT, "
        "title TEXT NOT NULL, "
        "desc TEXT, "
        "start_date TEXT, "
        "deadline TEXT, "
        "status TEXT DEFAULT 'Создана', "
        "is_archived INTEGER DEFAULT 0)");

    query.exec(
        "CREATE TABLE IF NOT EXISTS tasks ("
        "id INTEGER PRIMARY KEY AUTOINCREMENT, "
        "goal_id INTEGER, "
        "title TEXT NOT NULL, "
        "desc TEXT, "
        "deadline TEXT, "
        "is_completed INTEGER DEFAULT 0, "
        "notified INTEGER DEFAULT 0, "
        "FOREIGN KEY(goal_id) REFERENCES goals(id) ON DELETE CASCADE)");
}

int DatabaseManager::getGoalIdByTaskId(int taskId) const {
    QSqlQuery query(m_db);
    query.prepare("SELECT goal_id FROM tasks WHERE id = ?");
    query.addBindValue(taskId);
    if (query.exec() && query.next()) {
        return query.value(0).toInt();
    }
    return -1;
}

void DatabaseManager::recalculateGoalStatus(int goalId, bool triggeredByTaskAdd) {
    QSqlQuery goalQuery(m_db);
    goalQuery.prepare("SELECT title, status FROM goals WHERE id = ?");
    goalQuery.addBindValue(goalId);
    if (!goalQuery.exec() || !goalQuery.next()) return;

    QString goalTitle = goalQuery.value("title").toString();
    QString currentStatus = goalQuery.value("status").toString();

    if (currentStatus == "Отменена") return;

    QSqlQuery countQuery(m_db);
    countQuery.prepare("SELECT COUNT(*), COALESCE(SUM(is_completed), 0) FROM tasks WHERE goal_id = ?");
    countQuery.addBindValue(goalId);
    if (!countQuery.exec() || !countQuery.next()) return;

    int totalTasks = countQuery.value(0).toInt();
    int completedTasks = countQuery.value(1).toInt();

    QString newStatus = currentStatus;

    if (triggeredByTaskAdd && currentStatus == "Создана" && totalTasks > 0) {
        newStatus = "Активна";
    } else if (totalTasks > 0 && completedTasks == totalTasks) {
        if (currentStatus == "Активна") {
            newStatus = "Завершена";
        }
    } else if (totalTasks > 0 && completedTasks < totalTasks) {
        if (currentStatus == "Завершена") {
            newStatus = "Активна";
        }
    }

    if (newStatus != currentStatus) {
        QSqlQuery updateQuery(m_db);
        updateQuery.prepare("UPDATE goals SET status = ? WHERE id = ?");
        updateQuery.addBindValue(newStatus);
        updateQuery.addBindValue(goalId);

        if (updateQuery.exec()) {
            emit goalsChanged();
            if (newStatus == "Завершена") {
                emit goalCompleted(goalId, goalTitle);
            }
        }
    }
}

int DatabaseManager::addGoal(const QString& title, const QString& desc, const QString& deadline,
                             const QString& startDate) {
    QString actualStart = startDate.isEmpty() ? QDateTime::currentDateTime().toString("yyyy.MM.dd HH:mm") : startDate;

    QSqlQuery query(m_db);
    query.prepare(
        "INSERT INTO goals (title, desc, start_date, deadline, status, is_archived) "
        "VALUES (?, ?, ?, ?, 'Создана', 0)");

    query.addBindValue(title);
    query.addBindValue(desc);
    query.addBindValue(actualStart);
    query.addBindValue(deadline);

    if (query.exec()) {
        int newId = query.lastInsertId().toInt();
        emit goalsChanged();
        return newId;
    }
    return -1;
}

bool DatabaseManager::updateGoal(int goalId, const QString& title, const QString& desc, const QString& deadline,
                                 const QString& status, const QString& startDate) {
    QSqlQuery query(m_db);
    query.prepare(
        "UPDATE goals "
        "SET title = ?, desc = ?, start_date = ?, deadline = ?, status = ? "
        "WHERE id = ?");
    query.addBindValue(title);
    query.addBindValue(desc);
    query.addBindValue(startDate);
    query.addBindValue(deadline);
    query.addBindValue(status);
    query.addBindValue(goalId);

    if (query.exec()) {
        emit goalsChanged();
        return true;
    }
    return false;
}

bool DatabaseManager::deleteGoal(int goalId) {
    QSqlQuery query(m_db);
    query.prepare("DELETE FROM goals WHERE id = ?");
    query.addBindValue(goalId);

    if (query.exec()) {
        emit goalsChanged();
        emit tasksChanged(goalId);
        return true;
    }
    return false;
}

bool DatabaseManager::setGoalArchived(int goalId, bool archived) {
    QSqlQuery query(m_db);
    query.prepare("UPDATE goals SET is_archived = ? WHERE id = ?");
    query.addBindValue(archived ? 1 : 0);
    query.addBindValue(goalId);

    if (query.exec()) {
        emit goalsChanged();
        return true;
    }
    return false;
}

int DatabaseManager::copyGoal(int goalId) {
    QSqlQuery query(m_db);
    query.prepare("SELECT title, desc, deadline FROM goals WHERE id = ?");
    query.addBindValue(goalId);

    if (!query.exec() || !query.next()) return -1;

    QString title = query.value("title").toString() + " (Копия)";
    QString desc = query.value("desc").toString();
    QString deadline = query.value("deadline").toString();

    int newGoalId = addGoal(title, desc, deadline);
    if (newGoalId == -1) return -1;

    QVariantList tasks = getTasksForGoal(goalId);
    for (const QVariant& taskV : tasks) {
        QVariantMap task = taskV.toMap();
        addTask(newGoalId, task["title"].toString(), task["desc"].toString(), task["deadline"].toString());
    }
    return newGoalId;
}

QVariantList DatabaseManager::getAllGoals() const {
    QVariantList list;
    QSqlQuery query(
        "SELECT id, title, desc, start_date, deadline, status, is_archived "
        "FROM goals",
        m_db);

    while (query.next()) {
        QVariantMap map;
        map["id"] = query.value("id");
        map["title"] = query.value("title");
        map["desc"] = query.value("desc");
        map["startDate"] = query.value("start_date");
        map["deadline"] = query.value("deadline");
        map["status"] = query.value("status");
        map["isArchived"] = query.value("is_archived").toBool();

        QVariantList tasksList = getTasksForGoal(map["id"].toInt());
        map["tasks"] = tasksList;

        int totalTasks = tasksList.size();
        int completedTasks = 0;
        for (const QVariant& taskV : tasksList) {
            if (taskV.toMap()["isCompleted"].toBool()) {
                completedTasks++;
            }
        }
        map["progress"] = totalTasks > 0 ? qRound((completedTasks * 100.0) / totalTasks) : 0;

        list.append(map);
    }

    return list;
}

int DatabaseManager::addTask(int goalId, const QString& title, const QString& desc, const QString& deadline) {
    QSqlQuery query(m_db);
    query.prepare(
        "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) "
        "VALUES (?, ?, ?, ?, 0, 0)");

    query.addBindValue(goalId);
    query.addBindValue(title);
    query.addBindValue(desc);
    query.addBindValue(deadline);

    if (query.exec()) {
        int newId = query.lastInsertId().toInt();
        recalculateGoalStatus(goalId, true);
        emit tasksChanged(goalId);
        return newId;
    }
    return -1;
}

bool DatabaseManager::updateTask(int taskId, const QString& title, const QString& desc, const QString& deadline) {
    int goalId = getGoalIdByTaskId(taskId);
    if (goalId == -1) return false;

    QSqlQuery query(m_db);
    query.prepare(
        "UPDATE tasks "
        "SET title = ?, desc = ?, deadline = ? "
        "WHERE id = ?");
    query.addBindValue(title);
    query.addBindValue(desc);
    query.addBindValue(deadline);
    query.addBindValue(taskId);

    if (query.exec()) {
        emit tasksChanged(goalId);
        return true;
    }
    return false;
}

bool DatabaseManager::deleteTask(int taskId) {
    int goalId = getGoalIdByTaskId(taskId);
    if (goalId == -1) return false;

    QSqlQuery query(m_db);
    query.prepare("DELETE FROM tasks WHERE id = ?");
    query.addBindValue(taskId);

    if (query.exec()) {
        recalculateGoalStatus(goalId, false);
        emit tasksChanged(goalId);
        return true;
    }
    return false;
}

int DatabaseManager::copyTask(int taskId) {
    QSqlQuery query(m_db);
    query.prepare("SELECT goal_id, title, desc, deadline FROM tasks WHERE id = ?");
    query.addBindValue(taskId);

    if (!query.exec() || !query.next()) return -1;

    int goalId = query.value("goal_id").toInt();
    QString title = query.value("title").toString() + " (Копия)";
    QString desc = query.value("desc").toString();
    QString origDeadlineStr = query.value("deadline").toString();

    QDateTime leftDt = QDateTime::fromString(origDeadlineStr, "yyyy.MM.dd HH:mm");
    if (!leftDt.isValid()) {
        leftDt = QDateTime::fromString(origDeadlineStr, "yyyy.MM.dd");
    }
    if (!leftDt.isValid()) return -1;

    // Ищем правую границу: ближайшую следующую задачу или дедлайн цели
    QDateTime rightDt;
    QSqlQuery nextTaskQuery(m_db);
    nextTaskQuery.prepare(
        "SELECT deadline FROM tasks "
        "WHERE goal_id = ? AND deadline > ? "
        "ORDER BY deadline ASC LIMIT 1");
    nextTaskQuery.addBindValue(goalId);
    nextTaskQuery.addBindValue(origDeadlineStr);

    if (nextTaskQuery.exec() && nextTaskQuery.next()) {
        QString nextStr = nextTaskQuery.value(0).toString();
        rightDt = QDateTime::fromString(nextStr, "yyyy.MM.dd HH:mm");
        if (!rightDt.isValid()) rightDt = QDateTime::fromString(nextStr, "yyyy.MM.dd");
    } else {
        QSqlQuery goalQuery(m_db);
        goalQuery.prepare("SELECT deadline FROM goals WHERE id = ?");
        goalQuery.addBindValue(goalId);
        if (goalQuery.exec() && goalQuery.next()) {
            QString goalStr = goalQuery.value(0).toString();
            rightDt = QDateTime::fromString(goalStr, "yyyy.MM.dd HH:mm");
            if (!rightDt.isValid()) rightDt = QDateTime::fromString(goalStr, "yyyy.MM.dd");
        }
    }

    if (!rightDt.isValid()) return -1;

    // Строго невключительно с шагом 1 час
    qint64 hourSec = 3600;
    qint64 leftSec = leftDt.toSecsSinceEpoch();
    qint64 rightSec = rightDt.toSecsSinceEpoch();

    qint64 minSec = (leftSec / hourSec + 1) * hourSec;
    qint64 maxSec = ((rightSec - 1) / hourSec) * hourSec;

    if (minSec > maxSec) {
        return -1;  // Нет свободного окна минимум в 1 час
    }

    // Ставим копию на +1 час (или ровно в середину доступного окна)
    qint64 midSec = ((minSec + maxSec) / 2 / hourSec) * hourSec;
    qint64 targetSec = qBound(minSec, midSec, maxSec);
    QString newDeadline = QDateTime::fromSecsSinceEpoch(targetSec).toString("yyyy.MM.dd HH:mm");

    return addTask(goalId, title, desc, newDeadline);
}

bool DatabaseManager::setTaskCompleted(int taskId, bool completed) {
    int goalId = getGoalIdByTaskId(taskId);
    if (goalId == -1) return false;

    QSqlQuery query(m_db);
    query.prepare("UPDATE tasks SET is_completed = ? WHERE id = ?");
    query.addBindValue(completed ? 1 : 0);
    query.addBindValue(taskId);

    if (query.exec()) {
        recalculateGoalStatus(goalId, false);
        emit tasksChanged(goalId);
        return true;
    }
    return false;
}

QVariantList DatabaseManager::getTasksForGoal(int goalId) const {
    QVariantList list;
    QSqlQuery query(m_db);

    query.prepare(
        "SELECT id, goal_id, title, desc, deadline, is_completed, notified "
        "FROM tasks "
        "WHERE goal_id = ? "
        "ORDER BY deadline ASC");
    query.addBindValue(goalId);

    if (!query.exec()) return list;
    while (query.next()) {
        QVariantMap map;
        map["id"] = query.value("id");
        map["goalId"] = query.value("goal_id");
        map["title"] = query.value("title");
        map["desc"] = query.value("desc");
        map["deadline"] = query.value("deadline");
        map["isCompleted"] = query.value("is_completed").toBool();
        map["notified"] = query.value("notified").toBool();
        list.append(map);
    }
    return list;
}

bool DatabaseManager::restoreGoalState(int goalId, const QString& title, const QString& desc, const QString& deadline,
                                       const QString& status, const QString& startDate, const QVariantList& tasks) {
    if (!m_db.transaction()) return false;

    QSqlQuery updateGoalQ(m_db);
    updateGoalQ.prepare(
        "UPDATE goals "
        "SET title = ?, desc = ?, start_date = ?, deadline = ?, status = ? "
        "WHERE id = ?");
    updateGoalQ.addBindValue(title);
    updateGoalQ.addBindValue(desc);
    updateGoalQ.addBindValue(startDate);
    updateGoalQ.addBindValue(deadline);
    updateGoalQ.addBindValue(status);
    updateGoalQ.addBindValue(goalId);

    if (!updateGoalQ.exec()) {
        m_db.rollback();
        return false;
    }

    QSqlQuery clearTasksQ(m_db);
    clearTasksQ.prepare("DELETE FROM tasks WHERE goal_id = ?");
    clearTasksQ.addBindValue(goalId);
    if (!clearTasksQ.exec()) {
        m_db.rollback();
        return false;
    }

    for (const QVariant& taskV : tasks) {
        QVariantMap t = taskV.toMap();
        QSqlQuery insQ(m_db);
        insQ.prepare(
            "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) "
            "VALUES (?, ?, ?, ?, ?, ?)");
        insQ.addBindValue(goalId);
        insQ.addBindValue(t["title"].toString());
        insQ.addBindValue(t["desc"].toString());
        insQ.addBindValue(t["deadline"].toString());
        insQ.addBindValue(t["isCompleted"].toBool() ? 1 : 0);
        insQ.addBindValue(t["notified"].toBool() ? 1 : 0);

        if (!insQ.exec()) {
            m_db.rollback();
            return false;
        }
    }

    if (!m_db.commit()) {
        m_db.rollback();
        return false;
    }

    emit goalsChanged();
    emit tasksChanged(goalId);
    return true;
}
