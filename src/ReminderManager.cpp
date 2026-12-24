#include "ReminderManager.h"

#include <QDateTime>
#include <QVariantList>
#include <QVariantMap>

#include "DatabaseManager.h"
#include "SettingsManager.h"

ReminderManager::ReminderManager(QObject* parent) : QObject(parent) {
    m_timer.setInterval(5000);
    connect(&m_timer, &QTimer::timeout, this, &ReminderManager::checkNow);

    auto scheduleCheck = [this]() { QTimer::singleShot(300, this, &ReminderManager::checkNow); };

    SettingsManager* settings = SettingsManager::instance();
    connect(settings, &SettingsManager::reminderIndexChanged, this, scheduleCheck);
    connect(settings, &SettingsManager::notificationsChanged, this, scheduleCheck);

    DatabaseManager* db = DatabaseManager::instance();
    connect(db, &DatabaseManager::tasksChanged, this, scheduleCheck);
    connect(db, &DatabaseManager::goalsChanged, this, scheduleCheck);
}

void ReminderManager::start() {
    if (!m_timer.isActive()) {
        m_timer.start();
    }
    QTimer::singleShot(1500, this, &ReminderManager::checkNow);
}

int ReminderManager::reminderOffsetMinutes() const {
    SettingsManager* settings = SettingsManager::instance();
    return settings ? settings->reminderOffsetMinutes() : 30;
}

void ReminderManager::setDialogActive(bool active) {
    m_dialogOpen = active;
    if (!active) {
        QTimer::singleShot(500, this, &ReminderManager::checkNow);
    }
}

void ReminderManager::setEditingGoal(bool editing) {
    m_editingGoal = editing;
    if (!editing && !m_dialogOpen) {
        QTimer::singleShot(500, this, &ReminderManager::checkNow);
    }
}

void ReminderManager::checkNow() {
    if (m_dialogOpen || m_editingGoal) return;

    SettingsManager* settings = SettingsManager::instance();
    if (settings && !settings->notifications()) return;

    const int offsetMinutes = reminderOffsetMinutes();
    const QDateTime now = QDateTime::currentDateTime();

    const QVariantList goals = DatabaseManager::instance()->getAllGoals();
    for (const QVariant& goalV : goals) {
        const QVariantMap goal = goalV.toMap();
        if (goal["status"].toString() != "Активна" || goal["isArchived"].toBool()) {
            continue;
        }

        const int goalId = goal["id"].toInt();
        const QString goalTitle = goal["title"].toString();
        const QVariantList tasks = goal["tasks"].toList();

        for (const QVariant& taskV : tasks) {
            const QVariantMap task = taskV.toMap();
            if (task["isCompleted"].toBool() || task["notified"].toBool()) {
                continue;
            }

            const QString deadlineStr = task["deadline"].toString();
            QDateTime deadlineDt = QDateTime::fromString(deadlineStr, "yyyy.MM.dd HH:mm");
            if (!deadlineDt.isValid()) {
                deadlineDt = QDateTime::fromString(deadlineStr, "yyyy.MM.dd");
                if (deadlineDt.isValid()) deadlineDt.setTime(QTime(23, 59));
            }
            if (!deadlineDt.isValid()) continue;

            if (now >= deadlineDt.addSecs(-static_cast<qint64>(offsetMinutes) * 60)) {
                const int taskId = task["id"].toInt();
                DatabaseManager::instance()->markTaskNotified(taskId);
                m_dialogOpen = true;
                emit reminderTriggered(taskId, goalId, task["title"].toString(), goalTitle, deadlineStr);
                return;
            }
        }
    }
}

QString ReminderManager::postponeTask(int taskId, int addMinutes) {
    const QVariantList goals = DatabaseManager::instance()->getAllGoals();
    for (const QVariant& goalV : goals) {
        const QVariantMap goal = goalV.toMap();
        const QVariantList tasks = goal["tasks"].toList();

        for (int i = 0; i < tasks.size(); ++i) {
            const QVariantMap task = tasks[i].toMap();
            if (task["id"].toInt() != taskId) continue;

            const QString origStr = task["deadline"].toString();
            QDateTime origDt = QDateTime::fromString(origStr, "yyyy.MM.dd HH:mm");
            if (!origDt.isValid()) origDt = QDateTime::fromString(origStr, "yyyy.MM.dd");
            if (!origDt.isValid()) return QString();

            const QDateTime baseDt = qMax(origDt, QDateTime::currentDateTime());
            QDateTime targetDt = baseDt.addSecs(static_cast<qint64>(addMinutes) * 60);
            targetDt.setTime(QTime(targetDt.time().hour(), targetDt.time().minute(), 0));

            const QString rightStr =
                (i + 1 < tasks.size()) ? tasks[i + 1].toMap()["deadline"].toString() : goal["deadline"].toString();
            QDateTime rightDt = QDateTime::fromString(rightStr, "yyyy.MM.dd HH:mm");
            if (!rightDt.isValid()) rightDt = QDateTime::fromString(rightStr, "yyyy.MM.dd");

            if (rightDt.isValid() && targetDt >= rightDt) {
                return QString();
            }

            const QString newDeadlineStr = targetDt.toString("yyyy.MM.dd HH:mm");
            const bool ok = DatabaseManager::instance()->updateTask(taskId, task["title"].toString(),
                                                                    task["desc"].toString(), newDeadlineStr);
            return ok ? newDeadlineStr : QString();
        }
    }
    return QString();
}

bool ReminderManager::canCompleteTask(int taskId) {
    const QVariantList goals = DatabaseManager::instance()->getAllGoals();
    for (const QVariant& goalV : goals) {
        const QVariantMap goal = goalV.toMap();
        const QVariantList tasks = goal["tasks"].toList();

        for (int i = 0; i < tasks.size(); ++i) {
            const QVariantMap task = tasks[i].toMap();
            if (task["id"].toInt() != taskId) continue;

            if (i > 0 && !tasks[i - 1].toMap()["isCompleted"].toBool()) {
                return false;
            }
            return true;
        }
    }
    return false;
}

void ReminderManager::triggerTestReminder() {
    const QVariantList goals = DatabaseManager::instance()->getAllGoals();
    for (const QVariant& goalV : goals) {
        const QVariantMap goal = goalV.toMap();
        if (goal["status"].toString() != "Активна" || goal["isArchived"].toBool()) {
            continue;
        }

        const int goalId = goal["id"].toInt();
        const QString goalTitle = goal["title"].toString();
        const QVariantList tasks = goal["tasks"].toList();

        for (const QVariant& taskV : tasks) {
            const QVariantMap task = taskV.toMap();
            if (!task["isCompleted"].toBool()) {
                m_dialogOpen = true;
                emit reminderTriggered(task["id"].toInt(), goalId, task["title"].toString(), goalTitle,
                                       task["deadline"].toString());
                return;
            }
        }
    }
}
