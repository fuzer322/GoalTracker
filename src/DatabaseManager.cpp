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
    m_db = QSqlDatabase::addDatabase("QSQLITE");
    m_db.setDatabaseName(getDatabasePath());

    if (!m_db.open()) return false;
    createTables();
    return true;
}

void DatabaseManager::createTables() {
    QSqlQuery query;
    query.exec("PRAGMA foreign_keys = ON;");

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

int DatabaseManager::addGoal(const QString& title, const QString& desc, const QString& deadline,
                             const QString& startDate) {
    QString actualStart = startDate.isEmpty() ? QDate::currentDate().toString("yyyy.MM.dd") : startDate;

    QSqlQuery query;
    query.prepare(
        "INSERT INTO goals ("
        "title, desc, start_date, deadline, status, is_archived) "
        "VALUES (?, ?, ?, ?, 'Создана', 0)");

    query.addBindValue(title);
    query.addBindValue(desc);
    query.addBindValue(actualStart);
    query.addBindValue(deadline);

    if (query.exec()) return query.lastInsertId().toInt();
    return -1;
}

bool DatabaseManager::updateGoal(int goalId, const QString& title, const QString& desc, const QString& deadline,
                                 const QString& status, const QString& startDate) {
    QSqlQuery query;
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
    return query.exec();
}

bool DatabaseManager::deleteGoal(int goalId) {
    QSqlQuery query;
    query.prepare(
        "DELETE FROM goals "
        "WHERE id = ?");
    query.addBindValue(goalId);
    return query.exec();
}

bool DatabaseManager::setGoalArchived(int goalId, bool archived) {
    QSqlQuery query;
    query.prepare(
        "UPDATE goals "
        "SET is_archived = ? "
        "WHERE id = ?");
    query.addBindValue(archived);
    query.addBindValue(goalId);
    return query.exec();
}

int DatabaseManager::copyGoal(int goalId) {
    QSqlQuery query;
    query.prepare(
        "SELECT title, desc, deadline "
        "FROM goals "
        "WHERE id = ?");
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
        title = task["title"].toString();
        desc = task["desc"].toString();
        deadline = task["deadline"].toString();
        addTask(newGoalId, title, desc, deadline);
    }
    return newGoalId;
}

QVariantList DatabaseManager::getAllGoals() const {
    QVariantList list;
    QSqlQuery query(
        "SELECT id, title, desc, start_date, deadline, status, is_archived "
        "FROM goals");

    while (query.next()) {
        QVariantMap map;
        map["id"] = query.value("id");
        map["title"] = query.value("title");
        map["desc"] = query.value("desc");
        map["startDate"] = query.value("start_date");
        map["deadline"] = query.value("deadline");
        map["status"] = query.value("status");
        map["isArchived"] = query.value("is_archived");
        QVariantList tasksList = getTasksForGoal(map["id"].toInt());
        map["tasks"] = tasksList;

        int totalTasks = tasksList.size();
        int completedTasks = 0;
        for (const QVariant& taskV : tasksList) {
            QVariantMap task = taskV.toMap();
            if (task["isCompleted"].toBool()) {
                completedTasks++;
            }
        }
        map["progress"] = totalTasks > 0 ? qRound((completedTasks * 100.0) / totalTasks) : 0;

        list.append(map);
    }

    return list;
}

int DatabaseManager::addTask(int goalId, const QString& title, const QString& desc, const QString& deadline) {
    QSqlQuery query;
    query.prepare(
        "INSERT INTO tasks ("
        "goal_id, title, desc, deadline, is_completed, notified) "
        "VALUES (?, ?, ?, ?, 0, 0)");

    query.addBindValue(goalId);
    query.addBindValue(title);
    query.addBindValue(desc);
    query.addBindValue(deadline);

    if (query.exec()) return query.lastInsertId().toInt();
    return -1;
}

bool DatabaseManager::updateTask(int taskId, const QString& title, const QString& desc, const QString& deadline) {
    QSqlQuery query;
    query.prepare(
        "UPDATE tasks "
        "SET title = ?, desc = ?, deadline = ? "
        "WHERE id = ?");
    query.addBindValue(title);
    query.addBindValue(desc);
    query.addBindValue(deadline);
    query.addBindValue(taskId);
    return query.exec();
}

bool DatabaseManager::deleteTask(int taskId) {
    QSqlQuery query;
    query.prepare(
        "DELETE FROM tasks "
        "WHERE id = ?");
    query.addBindValue(taskId);
    return query.exec();
}

int DatabaseManager::copyTask(int taskId) {
    QSqlQuery query;
    query.prepare(
        "SELECT goal_id, title, desc, deadline "
        "FROM tasks "
        "WHERE id = ?");
    query.addBindValue(taskId);

    if (!query.exec() || !query.next()) return -1;

    int goalId = query.value("goal_id").toInt();
    QString title = query.value("title").toString() + " (Копия)";
    QString desc = query.value("desc").toString();
    QString deadline = query.value("deadline").toString();

    return addTask(goalId, title, desc, deadline);
}

bool DatabaseManager::setTaskCompleted(int taskId, bool completed) {
    QSqlQuery query;
    query.prepare(
        "UPDATE tasks "
        "SET is_completed = ? "
        "WHERE id = ?");
    query.addBindValue(completed);
    query.addBindValue(taskId);
    return query.exec();
}

QVariantList DatabaseManager::getTasksForGoal(int goalId) const {
    QVariantList list;
    QSqlQuery query;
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
        map["isCompleted"] = query.value("is_completed");
        map["notified"] = query.value("notified");
        list.append(map);
    }

    return list;
}
