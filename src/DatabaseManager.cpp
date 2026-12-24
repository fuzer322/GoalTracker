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

    if (!m_db.open()) {
        emit operationFailed("Не удалось открыть базу данных.");
        return false;
    }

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
        if (currentStatus == "Активна") newStatus = "Завершена";
    } else if (totalTasks > 0 && completedTasks < totalTasks) {
        if (currentStatus == "Завершена") newStatus = "Активна";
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
    emit operationFailed("Не удалось создать цель.");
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

    if (!query.exec() || !query.next()) {
        emit operationFailed("Не удалось найти исходную цель для копирования.");
        return -1;
    }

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
            if (taskV.toMap()["isCompleted"].toBool()) completedTasks++;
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
    emit operationFailed("Не удалось добавить этап.");
    return -1;
}

bool DatabaseManager::updateTask(int taskId, const QString& title, const QString& desc, const QString& deadline) {
    int goalId = getGoalIdByTaskId(taskId);
    if (goalId == -1) return false;

    QSqlQuery query(m_db);
    query.prepare(
        "UPDATE tasks "
        "SET title = ?, desc = ?, deadline = ?, notified = 0 "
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

    if (!query.exec() || !query.next()) {
        emit operationFailed("Не удалось найти этап для копирования.");
        return -1;
    }

    int goalId = query.value("goal_id").toInt();
    QString title = query.value("title").toString() + " (Копия)";
    QString desc = query.value("desc").toString();
    QString origDeadlineStr = query.value("deadline").toString();

    QDateTime leftDt = QDateTime::fromString(origDeadlineStr, "yyyy.MM.dd HH:mm");
    if (!leftDt.isValid()) leftDt = QDateTime::fromString(origDeadlineStr, "yyyy.MM.dd");
    if (!leftDt.isValid()) {
        emit operationFailed("Некорректный срок исходного этапа.");
        return -1;
    }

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

    if (!rightDt.isValid()) {
        emit operationFailed("Не удалось определить верхнюю границу для копии этапа.");
        return -1;
    }

    constexpr qint64 stepSec = 300;
    qint64 leftSec = leftDt.toSecsSinceEpoch();
    qint64 rightSec = rightDt.toSecsSinceEpoch();

    qint64 minSec = (leftSec / stepSec + 1) * stepSec;
    qint64 maxSec = ((rightSec - 1) / stepSec) * stepSec;

    if (minSec > maxSec) {
        emit operationFailed("Нет свободного окна (кратно 5 мин) для вставки копии этапа.");
        return -1;
    }

    qint64 midSec = ((minSec + maxSec) / 2 / stepSec) * stepSec;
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
    if (!m_db.transaction()) {
        emit operationFailed("Не удалось открыть транзакцию сохранения.");
        return false;
    }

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
        emit operationFailed("Ошибка сохранения параметров цели.");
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
            if (!updQ.exec()) {
                m_db.rollback();
                emit operationFailed("Ошибка обновления этапа цели.");
                return false;
            }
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
            if (!insQ.exec()) {
                m_db.rollback();
                emit operationFailed("Ошибка добавления этапа цели.");
                return false;
            }
            keptIds.insert(insQ.lastInsertId().toInt());
        }
    }

    QSqlQuery selQ(m_db);
    selQ.prepare("SELECT id FROM tasks WHERE goal_id = ?");
    selQ.addBindValue(goalId);
    if (!selQ.exec()) {
        m_db.rollback();
        emit operationFailed("Ошибка проверки этапов цели.");
        return false;
    }
    while (selQ.next()) {
        int existingId = selQ.value(0).toInt();
        if (!keptIds.contains(existingId)) {
            QSqlQuery delQ(m_db);
            delQ.prepare("DELETE FROM tasks WHERE id = ?");
            delQ.addBindValue(existingId);
            if (!delQ.exec()) {
                m_db.rollback();
                emit operationFailed("Ошибка удаления устаревшего этапа.");
                return false;
            }
        }
    }

    if (!m_db.commit()) {
        emit operationFailed("Ошибка фиксации изменений в базе данных.");
        return false;
    }

    recalculateGoalStatus(goalId, status == "Создана" && !tasks.isEmpty());
    emit goalsChanged();
    emit tasksChanged(goalId);
    return true;
}

void DatabaseManager::seedDemoData() {
    if (!m_db.transaction()) return;

    QSqlQuery query(m_db);
    query.exec("DELETE FROM tasks");
    query.exec("DELETE FROM goals");

    const QDateTime now = QDateTime::currentDateTime();

    auto fmt = [](const QDateTime& dt) { return dt.toString("yyyy.MM.dd HH:mm"); };
    auto rel = [&now](int daysOffset, int hoursOffset = 0, int minutesOffset = 0) {
        QDateTime dt = now.addDays(daysOffset).addSecs(hoursOffset * 3600 + minutesOffset * 60);
        int m = (dt.time().minute() / 5) * 5;
        dt.setTime(QTime(dt.time().hour(), m, 0));
        return dt.toString("yyyy.MM.dd HH:mm");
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

    // 1. "Завершена": 4 из 4 задач -> прогресс ровно 100%
    int id =
        insertGoal("Обустроить удобное рабочее место дома", "Собрать стол, настроить свет и убрать все лишние провода.",
                   rel(-22, 0), rel(-2, 0), "Завершена", false);
    insertTask(id, "Выбрать и заказать письменный стол", "Проверить размеры по нише у окна", rel(-19, 0), true);
    insertTask(id, "Собрать стол и отрегулировать кресло", "Настроить высоту подлокотников", rel(-14, 0), true);
    insertTask(id, "Повесить настольную лампу и полку", "Тёплый свет для вечерней работы", rel(-9, 0), true);
    insertTask(id, "Уложить провода в кабель-канал", "Закрепить удлинитель под столешницей", rel(-4, 0), true);

    // 2. "Активна" (начальный этап): 1 из 7 задач -> прогресс 14% (< 20%)
    id = insertGoal("Утеплить и привести в порядок балкон",
                    "Освободить пространство от коробок, покрасить стены и сделать стеллаж.", rel(-5, 0), rel(24, 0),
                    "Активна", false);
    insertTask(id, "Вынести старые коробки и хлам", "Рассортировать вещи на выброс и хранение", rel(-2, 0), true);
    insertTask(id, "Снять старое покрытие с пола", "Подготовить основание к выравниванию", rel(2, 0), false);
    insertTask(id, "Купить грунтовку, краску и герметик", "Подобрать влагостойкую краску", rel(6, 0), false);
    insertTask(id, "Заделать щели и загрунтовать стены", "Дать высохнуть сутки перед покраской", rel(10, 0), false);
    insertTask(id, "Покрасить стены в два слоя", "Светлый оттенок для визуального простора", rel(14, 0), false);
    insertTask(id, "Уложить напольное покрытие", "Постелить влагостойкий ламинат и плинтусы", rel(19, 0), false);
    insertTask(id, "Собрать узкий стеллаж для хранения", "Расставить контейнеры с инструментами", rel(23, 0), false);

    // 3. "Активна" (середина): 3 из 6 задач -> прогресс ровно 50%
    // 4-я задача поставлена ровно через 35 минут от текущего времени компьютера -> напоминание сработает через ~5 минут
    constexpr qint64 stepSec = 300;
    qint64 targetEpoch = ((now.toSecsSinceEpoch() + 35 * 60 + stepSec - 1) / stepSec) * stepSec;
    QDateTime reminderTaskDt = QDateTime::fromSecsSinceEpoch(targetEpoch);

    id = insertGoal("Подготовиться к поездке за город на выходные",
                    "Собрать вещи, проверить маршрут и подготовить машину к выезду.", rel(-4, 0),
                    fmt(reminderTaskDt.addDays(4)), "Активна", false);
    insertTask(id, "Забронировать домик у озера", "Уточнить время заезда и наличие парковки", rel(-3, 0), true);
    insertTask(id, "Составить маршрут и скачать офлайн-карты", "Отметить заправки и кафе по пути", rel(-1, -5), true);
    insertTask(id, "Собрать сумку с тёплой одеждой и аптечкой", "Не забыть зарядки и термос", rel(0, -2), true);
    insertTask(id, "Купить продукты и воду в дорогу", "Заехать в супермаркет за перекусом", fmt(reminderTaskDt), false);
    insertTask(id, "Заправить полный бак и проверить шины", "Выехать утром до пробок", fmt(reminderTaskDt.addDays(1)),
               false);
    insertTask(id, "Полить цветы и перекрыть воду перед выходом", "Проверить окна и электроприборы",
               fmt(reminderTaskDt.addDays(2)), false);

    // 4. "Активна" (почти завершена): 9 из 10 задач -> прогресс ровно 90% (80% - 99%)
    id = insertGoal("Пройти плановое обслуживание автомобиля", "Заменить расходники и подготовить машину к сезону.",
                    rel(-28, 0), rel(4, 0), "Активна", false);
    insertTask(id, "Записаться на диагностику в сервис", "Выбрать удобное время в субботу", rel(-26, 0), true);
    insertTask(id, "Заказать моторное масло и фильтры", "Масляный, воздушный и салонный", rel(-23, 0), true);
    insertTask(id, "Заменить масло и масляный фильтр", "Проверить отсутствие подтёков", rel(-19, 0), true);
    insertTask(id, "Поменять воздушный и салонный фильтры", "Очистить корпус фильтра", rel(-16, 0), true);
    insertTask(id, "Проверить тормозные колодки и диски", "Измерить остаток накладок", rel(-12, 0), true);
    insertTask(id, "Долить антифриз и тормозную жидкость", "Проверить плотность перед морозами", rel(-9, 0), true);
    insertTask(id, "Проверить аккумулятор и генератор", "Замерить напряжение под нагрузкой", rel(-6, 0), true);
    insertTask(id, "Заменить щётки стеклоочистителя", "Залить зимнюю омывайку", rel(-3, 0), true);
    insertTask(id, "Сделать балансировку и развал-схождение", "Выровнять давление во всех колёсах", rel(-1, 0), true);
    insertTask(id, "Заехать на комплексную мойку с воском", "Пропылесосить салон и багажник", rel(2, 0), false);

    // 5. "Отменена"
    id = insertGoal("Вырастить острый перец на подоконнике", "Посадить семена в горшки и настроить подсветку.",
                    rel(-18, 0), rel(-1, 0), "Отменена", false);
    insertTask(id, "Купить грунт, дренаж и горшки", "Выбрать кашпо с поддонами", rel(-16, 0), true);
    insertTask(id, "Замочить семена и высадить рассаду", "Поставить на тёплый подоконник", rel(-10, 0), false);
    insertTask(id, "Пересадить ростки в отдельные горшки", "Добавить удобрение для паслёновых", rel(-4, 0), false);

    // 6. Дополнительная "Активна" (быт): 2 из 4 задач -> прогресс 50%
    id = insertGoal("Перебрать гардероб и убрать несезонные вещи",
                    "Освободить полки в прихожей и отправить куртки в химчистку.", rel(-6, 0), rel(8, 0), "Активна",
                    false);
    insertTask(id, "Разобрать верхнюю одежду и обувь", "Отложить вещи, которые не носились год", rel(-4, 0), true);
    insertTask(id, "Отнести пуховик и пальто в химчистку", "Забрать квитанцию на пятницу", rel(-1, 0), true);
    insertTask(id, "Купить вакуумные пакеты и органайзеры", "Для компактного хранения на антресоли", rel(3, 0), false);
    insertTask(id, "Разложить вещи по коробам и подписать", "Убрать зимнюю обувь в коробки", rel(6, 0), false);

    // 7. Дополнительная "Создана" (без задач)
    insertGoal("Разобрать домашний архив документов и чеков",
               "Разложить договоры, гарантийные талоны и квитанции по папкам с разделителями.", rel(0, 0), rel(15, 0),
               "Создана", false);

    // 8. Дополнительная "Завершена" и в архиве (is_archived = true)
    id = insertGoal("Перевезти вещи со старой квартиры", "Упаковать технику, посуду и сдать ключи хозяину.",
                    rel(-45, 0), rel(-25, 0), "Завершена", true);
    insertTask(id, "Упаковать посуду и хрупкие вещи", "Подписать коробки по комнатам", rel(-40, 0), true);
    insertTask(id, "Заказать грузовую машину и грузчиков", "Перевезти мебель и бытовую технику", rel(-33, 0), true);
    insertTask(id, "Снять показания счётчиков и сдать ключи", "Подписать акт приёма-передачи", rel(-27, 0), true);

    m_db.commit();
    emit goalsChanged();
}
