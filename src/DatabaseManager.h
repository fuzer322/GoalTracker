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
    ~DatabaseManager();

    static DatabaseManager* instance() {
        static DatabaseManager manager;
        return &manager;
    }

    static DatabaseManager* create(QQmlEngine* qmlEngine, QJSEngine* jsEngine) {
        Q_UNUSED(qmlEngine)
        Q_UNUSED(jsEngine)
        DatabaseManager* inst = instance();
        QQmlEngine::setObjectOwnership(inst, QQmlEngine::CppOwnership);
        return inst;
    }

    Q_INVOKABLE bool initDatabase();
    Q_INVOKABLE void seedDemoData();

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
    Q_INVOKABLE bool markTaskNotified(int taskId);

    Q_INVOKABLE QVariantList getAllGoals() const;
    Q_INVOKABLE QVariantList getTasksForGoal(int goalId) const;

    Q_INVOKABLE bool saveGoalWithTasks(int goalId, const QString& title, const QString& desc, const QString& deadline,
                                       const QString& status, const QString& startDate, const QVariantList& tasks);

   signals:
    void goalsChanged();
    void tasksChanged(int goalId);
    void goalCompleted(int goalId, const QString& goalTitle);
    void operationFailed(const QString& message);

   private:
    explicit DatabaseManager(QObject* parent = nullptr);

    QSqlDatabase m_db;

    QString getDatabasePath() const;
    void createTables();
    int getGoalIdByTaskId(int taskId) const;
    void recalculateGoalStatus(int goalId, bool triggeredByTaskAdd = false);
};
