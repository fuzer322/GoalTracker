#include "SettingsManager.h"

#include <QDir>
#include <QFile>
#include <QStandardPaths>
#include <QJsonDocument>
#include <QJsonObject>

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

    emit themeNameChanged();
    emit startPageChanged();
    emit windowScaleChanged();
    emit notificationsChanged();
    emit reminderIndexChanged();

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
        if (obj.contains("notifications") && obj["notifications"].isBool()) m_notifications = obj["notifications"].toBool();
        if (obj.contains("reminderIndex") && obj["reminderIndex"].isDouble()) m_reminderIndex = obj["reminderIndex"].toInt();
    }
}

void SettingsManager::saveSettings() {
    QJsonObject obj;
    obj["themeName"] = m_themeName;
    obj["startPage"] = m_startPage;
    obj["windowScale"] = m_windowScale;
    obj["notifications"] = m_notifications;
    obj["reminderIndex"] = m_reminderIndex;

    QJsonDocument doc(obj);
    QString filePath = getSettingsFilePath();
    QFile file(filePath);

    if (file.open(QIODevice::WriteOnly)) {
        file.write(doc.toJson());
        file.close();
    }
}