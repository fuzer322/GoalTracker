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

    qint64 hourSec = 300;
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

        QDateTime now = QDateTime::currentDateTime();
        QDate today = now.date();

        auto fmt = [](const QDateTime& dt) { return dt.toString("yyyy.MM.dd HH:mm"); };
        auto atDay = [&today](int daysOffset, int hour, int minute = 0) {
            return QDateTime(today.addDays(daysOffset), QTime(hour, minute)).toString("yyyy.MM.dd HH:mm");
        };

        auto insertGoal = [&](const QString& title, const QString& desc, const QString& startStr, const QString& endStr,
                              const QString& status, bool archived) -> int {
            query.prepare(
                "INSERT INTO goals (title, desc, start_date, deadline, status, is_archived) "
                "VALUES (?, ?, ?, ?, ?, ?)");
            query.addBindValue(title);
            query.addBindValue(desc);
            query.addBindValue(startStr);
            query.addBindValue(endStr);
            query.addBindValue(status);
            query.addBindValue(archived ? 1 : 0);
            query.exec();
            return query.lastInsertId().toInt();
        };

        auto insertTask = [&](int goalId, const QString& title, const QString& desc, const QString& deadlineStr,
                              bool done) {
            query.prepare(
                "INSERT INTO tasks (goal_id, title, desc, deadline, is_completed, notified) "
                "VALUES (?, ?, ?, ?, ?, ?)");
            query.addBindValue(goalId);
            query.addBindValue(title);
            query.addBindValue(desc);
            query.addBindValue(deadlineStr);
            query.addBindValue(done ? 1 : 0);
            query.addBindValue(done ? 1 : 0);
            query.exec();
        };

        int id = -1;

        qint64 step5Min = 5 * 60;
        qint64 targetEpoch = ((now.toSecsSinceEpoch() + 35 * 60 + step5Min - 1) / step5Min) * step5Min;
        QDateTime soonTaskDt = QDateTime::fromSecsSinceEpoch(targetEpoch);

        id = insertGoal("Сдать отчёт по лабораторной работе",
                        "Проверить расчёты, оформить графики и отправить файл преподавателю до дедлайна.",
                        fmt(now.addSecs(-3 * 3600)), fmt(soonTaskDt.addDays(2)), "Активна", false);
        insertTask(id, "Свести экспериментальные данные в таблицу", "Проверить единицы измерения и погрешности",
                   fmt(now.addSecs(-3600)), true);
        insertTask(id, "Отправить готовый отчёт на проверку", "Загрузить PDF в учебный портал", fmt(soonTaskDt), false);
        insertTask(id, "Подготовить устные ответы на контрольные вопросы", "Повторить теорию по методичке",
                   fmt(soonTaskDt.addDays(1)), false);

        id = insertGoal("Подтянуть математику к пробнику",
                        "Разобрать сложные задания первой и второй части и прорешать варианты.", atDay(-35, 10),
                        atDay(-2, 20), "Завершена", false);
        insertTask(id, "Повторить формулы тригонометрии", "Выписать основные тождества и решить 15 примеров",
                   atDay(-28, 18), true);
        insertTask(id, "Разобрать задачи по стереометрии", "Потренироваться строить сечения в пирамиде и призме",
                   atDay(-19, 19), true);
        insertTask(id, "Решить два полных пробных варианта", "Засечь время как на настоящем экзамене", atDay(-10, 20),
                   true);
        insertTask(id, "Сделать работу над ошибками", "Разобрать с учителем номера, где были недочёты", atDay(-3, 19),
                   true);

        id = insertGoal("Выучить 200 новых слов по испанскому",
                        "Учить понемногу каждую неделю, чтобы свободнее читать тексты и понимать речь.", atDay(-5, 10),
                        atDay(85, 21), "Активна", false);
        insertTask(id, "Составить список слов по темам", "Выписать лексику про учёбу, путешествия и технологии",
                   atDay(-1, 18), true);
        insertTask(id, "Выучить первые 40 слов", "Повторять карточки по 15 минут перед сном", atDay(10, 20), false);
        insertTask(id, "Выучить ещё 40 слов и составить с ними фразы",
                   "Придумать по одному предложению на каждое слово", atDay(29, 20), false);
        insertTask(id, "Пройти мини-тест на половину списка", "Проверить себя без подглядывания в тетрадь",
                   atDay(47, 19), false);
        insertTask(id, "Выучить оставшиеся слова", "Закрепить сложные глаголы и прилагательные", atDay(70, 20), false);
        insertTask(id, "Повторить все 200 слов целиком", "Итоговая проверка по всем карточкам", atDay(84, 20), false);

        id = insertGoal("Подготовить проект по физике к защите",
                        "Собрать установку, провести замеры и сделать понятную презентацию для комиссии.",
                        atDay(-19, 10), atDay(26, 18), "Активна", false);
        insertTask(id, "Выбрать тему и утвердить план с учителем", "Определиться с опытом и списком приборов",
                   atDay(-15, 16), true);
        insertTask(id, "Собрать экспериментальную установку", "Проверить работу датчиков и сделать фото сборки",
                   atDay(-8, 18), true);
        insertTask(id, "Провести серию измерений и записать таблицу", "Сделать по 5 замеров для точности расчётов",
                   atDay(-2, 19), true);
        insertTask(id, "Оформить текстовую часть и графики", "Добавить выводы и сравнение с теорией", atDay(2, 18),
                   false);
        insertTask(id, "Сделать слайды презентации", "Подготовить 8–10 наглядных слайдов без лишнего текста",
                   atDay(16, 19), false);
        insertTask(id, "Отрепетировать выступление на 7 минут",
                   "Проговорить речь по таймеру и подготовить ответы на вопросы", atDay(24, 18), false);

        id = insertGoal("Навести порядок в комнате и на рабочем столе",
                        "Разобрать старые тетради, провода и подготовить удобное место для занятий.", atDay(-10, 12),
                        atDay(7, 21), "Активна", false);
        insertTask(id, "Разобрать бумаги и старые тетради за 10 класс",
                   "Оставить только нужные конспекты и справочники", atDay(-7, 18), true);
        insertTask(id, "Спрятать и подписать кабели за столом", "Скрепить провода стяжками, чтобы не путались",
                   atDay(-4, 19), true);
        insertTask(id, "Навести порядок на книжных полках", "Расставить учебники и художественные книги по разделам",
                   atDay(-2, 20), true);
        insertTask(id, "Протереть пыль и почистить клавиатуру с монитором", "Убрать всё лишнее со столешницы",
                   atDay(-1, 21), true);
        insertTask(id, "Вынести коробки и ненужные вещи", "Освободить место в шкафу перед выходными", atDay(5, 19),
                   false);

        id = insertGoal("Научиться собирать кубик Рубика за минуту",
                        "Освоить базовый метод и ускорить сборку с помощью формул.", atDay(-49, 12), atDay(-15, 20),
                        "Отменена", false);
        insertTask(id, "Смазать кубик и настроить натяжение", "Чтобы грани крутились плавно без заеданий",
                   atDay(-44, 18), true);
        insertTask(id, "Выучить сборку первых двух слоёв", "Отработать алгоритмы до автоматизма", atDay(-32, 19),
                   false);
        insertTask(id, "Запомнить формулы верхнего слоя", "Потренироваться на время с секундомером", atDay(-18, 18),
                   false);

        id = insertGoal("Прочитать «Преступление и наказание» по программе",
                        "Дочитать роман до конца четверти и выписать цитаты для сочинения.", atDay(-40, 10),
                        atDay(8, 21), "Активна", false);
        insertTask(id, "Прочитать первую и вторую части", "Познакомиться с завязкой и основными героями",
                   atDay(-25, 20), true);
        insertTask(id, "Прочитать третью часть романа", "Отметить ключевые споры и диалоги", atDay(3, 20), false);
        insertTask(id, "Прочитать четвёртую и пятую части", "Записать краткий пересказ событий по главам", atDay(5, 20),
                   false);
        insertTask(id, "Дочитать шестую часть и эпилог", "Завершить чтение полного текста книги", atDay(7, 19), false);
        insertTask(id, "Выписать 10 цитат для итогового сочинения", "Сгруппировать цитаты по темам выбора и совести",
                   atDay(8, 18), false);

        insertGoal("Накопить на новые беспроводные наушники",
                   "Откладывать с карманных денег и подработки до конца сезона.", atDay(0, 0), atDay(130, 20),
                   "Создана", false);

        id = insertGoal("Сдать нормативы ГТО по бегу и подтягиваниям",
                        "Подготовиться к школьному дню здоровья и сдать на золотой знак.", atDay(-95, 10),
                        atDay(-60, 18), "Завершена", true);
        insertTask(id, "Проверить текущие результаты на стадионе", "Засечь время на 100 метров и 2 километра",
                   atDay(-85, 17), true);
        insertTask(id, "Тренироваться на турнике 3 раза в неделю", "Довести количество подтягиваний до норматива",
                   atDay(-70, 18), true);
        insertTask(id, "Пройти официальную сдачу нормативов", "Сдать бег, подтягивания и наклон вперёд", atDay(-62, 15),
                   true);
    }
    m_db.commit();

    emit goalsChanged();
}
