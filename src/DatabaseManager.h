#pragma once

#include <QObject>
#include <QSqlDatabase>
#include <QSqlQuery>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml>

class DatabaseManager : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

   public:
    explicit DatabaseManager(QObject* parent = nullptr);
    ~DatabaseManager();

    static DatabaseManager* instance() {
        static DatabaseManager manager;
        return &manager;
    }

    Q_INVOKABLE bool initDatabase();

    Q_INVOKABLE int addGoal(const QString& title, const QString& desc, const QString& deadline,
                            const QString& startDate = QString());
    Q_INVOKABLE bool updateGoal(int goalId, const QString& title, const QString& desc, const QString& deadline,
                                const QString& status, const QString& startDate);
    Q_INVOKABLE bool deleteGoal(int goalId);
    Q_INVOKABLE bool setGoalArchived(int goalId, bool archived);
    Q_INVOKABLE int copyGoal(int goalId);

    Q_INVOKABLE int addTask(int goalId, const QString& title, const QString& desc, const QString& deadline);
    Q_INVOKABLE bool updateTask(int taskId, const QString& title, const QString& desc, const QString& deadline);
    Q_INVOKABLE bool deleteTask(int taskId);
    Q_INVOKABLE int copyTask(int taskId);
    Q_INVOKABLE bool setTaskCompleted(int taskId, bool completed);

    Q_INVOKABLE QVariantList getAllGoals() const;
    Q_INVOKABLE QVariantList getTasksForGoal(int goalId) const;

   private:
    QSqlDatabase m_db;
    QString getDatabasePath() const;
    void createTables();
    bool isDatabaseEmpty() const;
};
