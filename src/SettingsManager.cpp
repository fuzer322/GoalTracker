#include "SettingsManager.h"

#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>

SettingsManager::SettingsManager(QObject* parent) : QObject(parent) { loadSettings(); }

QString SettingsManager::getSettingsFilePath() const {
    QString dirPath = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir dir(dirPath);
    if (!dir.exists()) {
        dir.mkpath(".");
    }
    return dirPath + "/settings.json";
}

QString SettingsManager::themeName() const { return m_themeName; }
void SettingsManager::setThemeName(const QString& name) {
    if (m_themeName != name) {
        m_themeName = name;
        emit themeNameChanged();
        saveSettings();
    }
}

int SettingsManager::startPage() const { return m_startPage; }
void SettingsManager::setStartPage(int page) {
    if (m_startPage != page) {
        m_startPage = page;
        emit startPageChanged();
        saveSettings();
    }
}

double SettingsManager::windowScale() const { return m_windowScale; }
void SettingsManager::setWindowScale(double scale) {
    if (qAbs(m_windowScale - scale) > 0.001) {
        m_windowScale = scale;
        emit windowScaleChanged();
        saveSettings();
    }
}

bool SettingsManager::notifications() const { return m_notifications; }
void SettingsManager::setNotifications(bool enabled) {
    if (m_notifications != enabled) {
        m_notifications = enabled;
        emit notificationsChanged();
        saveSettings();
    }
}

int SettingsManager::reminderIndex() const { return m_reminderIndex; }
void SettingsManager::setReminderIndex(int index) {
    if (m_reminderIndex != index) {
        m_reminderIndex = index;
        emit reminderIndexChanged();
        saveSettings();
    }
}

void SettingsManager::resetToDefaults() {
    m_themeName = "light";
    m_startPage = 0;
    m_windowScale = 1.0;
    m_notifications = true;
    m_reminderIndex = 1;

    m_filterActive = true;
    m_filterCreated = true;
    m_filterCompleted = true;
    m_filterCancelled = true;
    m_filterArchived = false;

    emit themeNameChanged();
    emit startPageChanged();
    emit windowScaleChanged();
    emit notificationsChanged();
    emit reminderIndexChanged();

    emit filterActiveChanged();
    emit filterCreatedChanged();
    emit filterCompletedChanged();
    emit filterCancelledChanged();
    emit filterArchivedChanged();

    saveSettings();
}

void SettingsManager::loadSettings() {
    QString filePath = getSettingsFilePath();
    QFile file(filePath);

    if (!file.open(QIODevice::ReadOnly)) return;
    QByteArray data = file.readAll();
    file.close();

    QJsonDocument doc = QJsonDocument::fromJson(data);
    if (doc.isObject()) {
        QJsonObject obj = doc.object();
        if (obj.contains("themeName") && obj["themeName"].isString()) m_themeName = obj["themeName"].toString();
        if (obj.contains("startPage") && obj["startPage"].isDouble()) m_startPage = obj["startPage"].toInt();
        if (obj.contains("windowScale") && obj["windowScale"].isDouble()) m_windowScale = obj["windowScale"].toDouble();
        if (obj.contains("notifications") && obj["notifications"].isBool())
            m_notifications = obj["notifications"].toBool();
        if (obj.contains("reminderIndex") && obj["reminderIndex"].isDouble())
            m_reminderIndex = obj["reminderIndex"].toInt();
        if (obj.contains("filterActive") && obj["filterActive"].isBool()) m_filterActive = obj["filterActive"].toBool();
        if (obj.contains("filterCreated") && obj["filterCreated"].isBool())
            m_filterCreated = obj["filterCreated"].toBool();
        if (obj.contains("filterCompleted") && obj["filterCompleted"].isBool())
            m_filterCompleted = obj["filterCompleted"].toBool();
        if (obj.contains("filterCancelled") && obj["filterCancelled"].isBool())
            m_filterCancelled = obj["filterCancelled"].toBool();
        if (obj.contains("filterArchived") && obj["filterArchived"].isBool())
            m_filterArchived = obj["filterArchived"].toBool();
        if (obj.contains("windowWidth") && obj["windowWidth"].isDouble())
            m_windowWidth = qMax(600, obj["windowWidth"].toInt());
        if (obj.contains("windowHeight") && obj["windowHeight"].isDouble())
            m_windowHeight = qMax(450, obj["windowHeight"].toInt());
        if (obj.contains("sidebarCollapsed") && obj["sidebarCollapsed"].isBool())
            m_sidebarCollapsed = obj["sidebarCollapsed"].toBool();
    }
}

void SettingsManager::saveSettings() {
    QJsonObject obj;
    obj["themeName"] = m_themeName;
    obj["startPage"] = m_startPage;
    obj["windowScale"] = m_windowScale;
    obj["notifications"] = m_notifications;
    obj["reminderIndex"] = m_reminderIndex;
    obj["filterActive"] = m_filterActive;
    obj["filterCreated"] = m_filterCreated;
    obj["filterCompleted"] = m_filterCompleted;
    obj["filterCancelled"] = m_filterCancelled;
    obj["filterArchived"] = m_filterArchived;
    obj["windowWidth"] = m_windowWidth;
    obj["windowHeight"] = m_windowHeight;
    obj["sidebarCollapsed"] = m_sidebarCollapsed;

    QJsonDocument doc(obj);
    QString filePath = getSettingsFilePath();
    QFile file(filePath);

    if (file.open(QIODevice::WriteOnly)) {
        file.write(doc.toJson());
        file.close();
    }
}

bool SettingsManager::filterActive() const { return m_filterActive; }
void SettingsManager::setFilterActive(bool value) {
    if (m_filterActive != value) {
        m_filterActive = value;
        emit filterActiveChanged();
        saveSettings();
    }
}

bool SettingsManager::filterCreated() const { return m_filterCreated; }
void SettingsManager::setFilterCreated(bool value) {
    if (m_filterCreated != value) {
        m_filterCreated = value;
        emit filterCreatedChanged();
        saveSettings();
    }
}

bool SettingsManager::filterCompleted() const { return m_filterCompleted; }
void SettingsManager::setFilterCompleted(bool value) {
    if (m_filterCompleted != value) {
        m_filterCompleted = value;
        emit filterCompletedChanged();
        saveSettings();
    }
}

bool SettingsManager::filterCancelled() const { return m_filterCancelled; }
void SettingsManager::setFilterCancelled(bool value) {
    if (m_filterCancelled != value) {
        m_filterCancelled = value;
        emit filterCancelledChanged();
        saveSettings();
    }
}

bool SettingsManager::filterArchived() const { return m_filterArchived; }
void SettingsManager::setFilterArchived(bool value) {
    if (m_filterArchived != value) {
        m_filterArchived = value;
        emit filterArchivedChanged();
        saveSettings();
    }
}

void SettingsManager::setWindowWidth(int w) {
    if (w > 200 && m_windowWidth != w) {
        m_windowWidth = w;
        emit windowWidthChanged();
        saveSettings();
    }
}

void SettingsManager::setWindowHeight(int h) {
    if (h > 200 && m_windowHeight != h) {
        m_windowHeight = h;
        emit windowHeightChanged();
        saveSettings();
    }
}

void SettingsManager::setSidebarCollapsed(bool collapsed) {
    if (m_sidebarCollapsed != collapsed) {
        m_sidebarCollapsed = collapsed;
        emit sidebarCollapsedChanged();
        saveSettings();
    }
}

void SettingsManager::saveWindowState(int w, int h, bool collapsed) {
    bool changed = false;
    if (w > 200 && m_windowWidth != w) {
        m_windowWidth = w;
        emit windowWidthChanged();
        changed = true;
    }
    if (h > 200 && m_windowHeight != h) {
        m_windowHeight = h;
        emit windowHeightChanged();
        changed = true;
    }
    if (m_sidebarCollapsed != collapsed) {
        m_sidebarCollapsed = collapsed;
        emit sidebarCollapsedChanged();
        changed = true;
    }
    if (changed) {
        saveSettings();
    }
}
