#include "DatabaseManager.h"

#include <QDate>
#include <QDir>
#include <QSet>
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
    QSqlQuery query(m_db);
    query.prepare(
        "INSERT INTO goals (title, desc, start_date, deadline, status, is_archived) "
        "VALUES (?, ?, ?, ?, 'Создана', 0)");
    query.addBindValue(title);
    query.addBindValue(desc);
    query.addBindValue(startDate);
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
        "SET title = ?, desc = ?, deadline = ?, notified = 0  "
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

    qint64 hourSec = 3600;
    qint64 leftSec = leftDt.toSecsSinceEpoch();
    qint64 rightSec = rightDt.toSecsSinceEpoch();

    qint64 minSec = (leftSec / hourSec + 1) * hourSec;
    qint64 maxSec = ((rightSec - 1) / hourSec) * hourSec;

    if (minSec > maxSec) {
        return -1;
    }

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

bool DatabaseManager::markTaskNotified(int taskId) {
    QSqlQuery query(m_db);
    query.prepare("UPDATE tasks SET notified = 1 WHERE id = ?");
    query.addBindValue(taskId);
    return query.exec();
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

bool DatabaseManager::saveGoalWithTasks(int goalId, const QString& title, const QString& desc, const QString& deadline,
                                        const QString& status, const QString& startDate, const QVariantList& tasks) {
    m_db.transaction();

    QSqlQuery goalQ(m_db);
    goalQ.prepare(
        "UPDATE goals "
        "SET title = ?, desc = ?, start_date = ?, deadline = ?, status = ? "
        "WHERE id = ?");
    goalQ.addBindValue(title);
    goalQ.addBindValue(desc);
    goalQ.addBindValue(startDate);
    goalQ.addBindValue(deadline);
    goalQ.addBindValue(status);
    goalQ.addBindValue(goalId);

    if (!goalQ.exec()) {
        m_db.rollback();
        return false;
    }

    QSet<int> keptIds;
    for (const QVariant& taskV : tasks) {
        QVariantMap t = taskV.toMap();
        int tId = t["id"].toInt();
        QString tTitle = t["title"].toString();
        QString tDesc = t["desc"].toString();
        QString tDeadline = t["deadline"].toString();
        bool tDone = t["isCompleted"].toBool();

        if (tId > 0) {
            keptIds.insert(tId);
            QSqlQuery updQ(m_db);
            updQ.prepare(
                "UPDATE tasks "
                "SET title = ?, desc = ?, deadline = ?, is_completed = ?, "
                "notified = CASE WHEN deadline != ? THEN 0 ELSE notified END "
                "WHERE id = ? AND goal_id = ?");
            updQ.addBindValue(tTitle);
            updQ.addBindValue(tDesc);
            updQ.addBindValue(tDeadline);
            updQ.addBindValue(tDone ? 1 : 0);
            updQ.addBindValue(tDeadline);
            updQ.addBindValue(tId);
            updQ.addBindValue(goalId);
            updQ.exec();
        } else {
            QSqlQuery insQ(m_db);
            insQ.prepare(
                "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) "
                "VALUES (?, ?, ?, ?, ?, 0)");
            insQ.addBindValue(goalId);
            insQ.addBindValue(tTitle);
            insQ.addBindValue(tDesc);
            insQ.addBindValue(tDeadline);
            insQ.addBindValue(tDone ? 1 : 0);
            if (insQ.exec()) {
                keptIds.insert(insQ.lastInsertId().toInt());
            }
        }
    }

    QSqlQuery selQ(m_db);
    selQ.prepare("SELECT id FROM tasks WHERE goal_id = ?");
    selQ.addBindValue(goalId);
    if (selQ.exec()) {
        while (selQ.next()) {
            int existingId = selQ.value(0).toInt();
            if (!keptIds.contains(existingId)) {
                QSqlQuery delQ(m_db);
                delQ.prepare("DELETE FROM tasks WHERE id = ?");
                delQ.addBindValue(existingId);
                delQ.exec();
            }
        }
    }

    m_db.commit();

    recalculateGoalStatus(goalId, status == "Создана" && !tasks.isEmpty());
    emit goalsChanged();
    emit tasksChanged(goalId);
    return true;
}

void DatabaseManager::seedDemoData() {
    m_db.transaction();
    {
        QSqlQuery query(m_db);
        query.exec("DELETE FROM tasks");
        query.exec("DELETE FROM goals");

        int id = -1;

        // 1. Завершена (4/4 -> 100%, критерий ТЗ: >= 3 выполненных задач)
        query.exec(
            "INSERT INTO goals (title, desc, start_date, deadline, status, is_archived) VALUES ('Подтянуть математику "
            "к "
            "пробнику', 'Разобрать сложные задания первой и второй части и прорешать варианты.', '2026.11.15 10:00', "
            "'2026.12.18 20:00', 'Завершена', 0)");
        id = query.lastInsertId().toInt();
        query.exec(
            QString(
                "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Повторить "
                "формулы тригонометрии', 'Выписать основные тождества и решить 15 примеров', '2026.11.22 18:00', 1, 1)")
                .arg(id));
        query.exec(
            QString(
                "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Разобрать "
                "задачи "
                "по стереометрии', 'Потренироваться строить сечения в пирамиде и призме', '2026.12.01 19:00', 1, 1)")
                .arg(id));
        query.exec(
            QString(
                "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Решить два "
                "полных пробных варианта', 'Засечь время как на настоящем экзамене', '2026.12.10 20:00', 1, 1)")
                .arg(id));
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Сделать "
                    "работу над ошибками', 'Разобрать с учителем номера, где были недочёты', '2026.12.17 19:00', 1, 1)")
                .arg(id));

        // 2. Активна, прогресс до 20% (1/6 -> 17%, критерий ТЗ: >= 4 задач, до 20%)
        query.exec(
            "INSERT INTO goals (title, desc, start_date, deadline, status, is_archived) VALUES ('Выучить 200 новых "
            "слов по "
            "испанскому', 'Учить понемногу каждую неделю, чтобы свободнее читать тексты и понимать речь.', '2026.12.15 "
            "10:00', '2027.03.15 21:00', 'Активна', 0)");
        id = query.lastInsertId().toInt();
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Составить "
                    "список "
                    "слов по темам', 'Выписать лексику про учёбу, путешествия и технологии', '2026.12.19 18:00', 1, 1)")
                .arg(id));
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Выучить "
                    "первые 40 слов', 'Повторять карточки по 15 минут перед сном', '2026.12.30 20:00', 0, 0)")
                .arg(id));
        query.exec(QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, "
                           "'Выучить ещё 40 слов и составить с ними фразы', 'Придумать по одному предложению на каждое "
                           "слово', '2027.01.18 20:00', 0, 0)")
                       .arg(id));
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Пройти "
                    "мини-тест "
                    "на половину списка', 'Проверить себя без подглядывания в тетрадь', '2027.02.05 19:00', 0, 0)")
                .arg(id));
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Выучить "
                    "оставшиеся слова', 'Закрепить сложные глаголы и прилагательные', '2027.02.28 20:00', 0, 0)")
                .arg(id));
        query.exec(
            QString(
                "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Повторить все "
                "200 слов целиком', 'Итоговая проверка по всем карточкам', '2027.03.14 20:00', 0, 0)")
                .arg(id));

        // 3. Активна, прогресс 50% (3/6 -> 50%, критерий ТЗ: >= 5 этапов, 50% + индикация скорого дедлайна этапа)
        query.exec(
            "INSERT INTO goals (title, desc, start_date, deadline, status, is_archived) VALUES ('Подготовить проект по "
            "физике к защите', 'Собрать установку, провести замеры и сделать понятную презентацию для комиссии.', "
            "'2026.12.01 10:00', '2027.01.15 18:00', 'Активна', 0)");
        id = query.lastInsertId().toInt();
        query.exec(
            QString(
                "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Выбрать тему "
                "и утвердить план с учителем', 'Определиться с опытом и списком приборов', '2026.12.05 16:00', 1, 1)")
                .arg(id));
        query.exec(QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, "
                           "'Собрать экспериментальную установку', 'Проверить работу датчиков и сделать фото сборки', "
                           "'2026.12.12 18:00', 1, 1)")
                       .arg(id));
        query.exec(QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, "
                           "'Провести серию "
                           "измерений и записать таблицу', 'Сделать по 5 замеров для точности расчётов', '2026.12.18 "
                           "19:00', 1, 1)")
                       .arg(id));
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Оформить "
                    "текстовую часть и графики', 'Добавить выводы и сравнение с теорией', '2026.12.22 18:00', 0, 0)")
                .arg(id));
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Сделать "
                    "слайды "
                    "презентации', 'Подготовить 8–10 наглядных слайдов без лишнего текста', '2027.01.05 19:00', 0, 0)")
                .arg(id));
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, "
                    "'Отрепетировать выступление на 7 минут', 'Проговорить речь по таймеру и подготовить ответы на "
                    "вопросы', '2027.01.13 18:00', 0, 0)")
                .arg(id));

        // 4. Активна, прогресс 80%–99% (4/5 -> 80%, критерий ТЗ: 80% - 99%)
        query.exec(
            "INSERT INTO goals (title, desc, start_date, deadline, status, is_archived) VALUES ('Навести порядок в "
            "комнате "
            "и на рабочем столе', 'Разобрать старые тетради, провода и подготовить удобное место для занятий.', "
            "'2026.12.10 12:00', '2026.12.27 21:00', 'Активна', 0)");
        id = query.lastInsertId().toInt();
        query.exec(QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, "
                           "'Разобрать бумаги и старые тетради за 10 класс', 'Оставить только нужные конспекты и "
                           "справочники', '2026.12.13 18:00', 1, 1)")
                       .arg(id));
        query.exec(
            QString(
                "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Спрятать и "
                "подписать кабели за столом', 'Скрепить провода стяжками, чтобы не путались', '2026.12.16 19:00', 1, "
                "1)")
                .arg(id));
        query.exec(QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, "
                           "'Навести порядок "
                           "на книжных полках', 'Расставить учебники и художественные книги по разделам', '2026.12.18 "
                           "20:00', 1, 1)")
                       .arg(id));
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Протереть "
                    "пыль и "
                    "почистить клавиатуру с монитором', 'Убрать всё лишнее со столешницы', '2026.12.19 21:00', 1, 1)")
                .arg(id));
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Вынести "
                    "коробки и ненужные вещи', 'Освободить место в шкафу перед Новым годом', '2026.12.25 19:00', 0, 0)")
                .arg(id));

        // 5. Отменена (критерий ТЗ: одна цель со статусом "Отменена")
        query.exec(
            "INSERT INTO goals (title, desc, start_date, deadline, status, is_archived) VALUES ('Научиться собирать "
            "кубик "
            "Рубика за минуту', 'Освоить базовый метод и ускорить сборку с помощью формул.', '2026.11.01 12:00', "
            "'2026.12.05 20:00', 'Отменена', 0)");
        id = query.lastInsertId().toInt();
        query.exec(
            QString(
                "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Смазать кубик "
                "и настроить натяжение', 'Чтобы грани крутились плавно без заеданий', '2026.11.06 18:00', 1, 1)")
                .arg(id));
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Выучить "
                    "сборку первых двух слоёв', 'Отработать алгоритмы до автоматизма', '2026.11.18 19:00', 0, 0)")
                .arg(id));
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Запомнить "
                    "формулы верхнего слоя', 'Потренироваться на время с секундомером', '2026.12.02 18:00', 0, 0)")
                .arg(id));

        // 6. Активна, отстающая по графику (1/5 -> 20%, большая часть времени с 10 ноября уже прошла)
        query.exec(
            "INSERT INTO goals (title, desc, start_date, deadline, status, is_archived) VALUES ('Прочитать "
            "«Преступление и "
            "наказание» по программе', 'Дочитать роман до конца четверти и выписать цитаты для сочинения.', "
            "'2026.11.10 "
            "10:00', '2026.12.28 21:00', 'Активна', 0)");
        id = query.lastInsertId().toInt();
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Прочитать "
                    "первую и вторую части', 'Познакомиться с завязкой и основными героями', '2026.11.25 20:00', 1, 1)")
                .arg(id));
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Прочитать "
                    "третью часть романа', 'Отметить ключевые споры и диалоги', '2026.12.23 20:00', 0, 0)")
                .arg(id));
        query.exec(
            QString(
                "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Прочитать "
                "четвёртую и пятую части', 'Записать краткий пересказ событий по главам', '2026.12.25 20:00', 0, 0)")
                .arg(id));
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Дочитать "
                    "шестую часть и эпилог', 'Завершить чтение полного текста книги', '2026.12.27 19:00', 0, 0)")
                .arg(id));
        query.exec(
            QString(
                "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Выписать 10 "
                "цитат "
                "для итогового сочинения', 'Сгруппировать цитаты по темам выбора и совести', '2026.12.28 18:00', 0, 0)")
                .arg(id));

        // 7. Создана (без задач)
        query.exec(
            "INSERT INTO goals (title, desc, start_date, deadline, status, is_archived) VALUES ('Накопить на новые "
            "беспроводные наушники', 'Откладывать с карманных денег и подработки до конца весны.', '2026.12.20 00:00', "
            "'2027.05.01 20:00', 'Создана', 0)");

        // 8. В архиве
        query.exec(
            "INSERT INTO goals (title, desc, start_date, deadline, status, is_archived) VALUES ('Сдать нормативы ГТО "
            "по "
            "бегу и подтягиваниям', 'Подготовиться к школьному дню здоровья и сдать на золотой знак.', '2026.09.15 "
            "10:00', "
            "'2026.10.20 18:00', 'Завершена', 1)");
        id = query.lastInsertId().toInt();
        query.exec(
            QString("INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Проверить "
                    "текущие "
                    "результаты на стадионе', 'Засечь время на 100 метров и 2 километра', '2026.09.25 17:00', 1, 1)")
                .arg(id));
        query.exec(
            QString(
                "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Тренироваться "
                "на "
                "турнике 3 раза в неделю', 'Довести количество подтягиваний до норматива', '2026.10.10 18:00', 1, 1)")
                .arg(id));
        query.exec(
            QString(
                "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) VALUES (%1, 'Пройти "
                "официальную сдачу нормативов', 'Сдать бег, подтягивания и наклон вперёд', '2026.10.18 15:00', 1, 1)")
                .arg(id));
    }
    m_db.commit();

    emit goalsChanged();
}
