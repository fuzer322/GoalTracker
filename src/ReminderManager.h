#pragma once

#include <QObject>
#include <QString>
#include <QTimer>
#include <QtQml>

class ReminderManager : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

   public:
    explicit ReminderManager(QObject* parent = nullptr);

    static ReminderManager* instance() {
        static ReminderManager manager;
        return &manager;
    }

    static ReminderManager* create(QQmlEngine* qmlEngine, QJSEngine* jsEngine) {
        Q_UNUSED(qmlEngine)
        Q_UNUSED(jsEngine)
        ReminderManager* inst = instance();
        QQmlEngine::setObjectOwnership(inst, QQmlEngine::CppOwnership);
        return inst;
    }

    Q_INVOKABLE void start();

    Q_INVOKABLE void setDialogActive(bool active);
    Q_INVOKABLE void setEditingGoal(bool editing);

    Q_INVOKABLE void checkNow();
    Q_INVOKABLE QString postponeTask(int taskId, int addMinutes);
    Q_INVOKABLE bool canCompleteTask(int taskId);
    Q_INVOKABLE void triggerTestReminder();

   signals:
    void reminderTriggered(int taskId, int goalId, const QString& taskTitle, const QString& goalTitle,
                           const QString& deadline);

   private:
    QTimer m_timer;
    bool m_dialogOpen = false;
    bool m_editingGoal = false;
    int reminderOffsetMinutes() const;
};
