#pragma once

#include <QObject>
#include <QString>
#include <QtQml>

class SettingsManager : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QString themeName READ themeName WRITE setThemeName NOTIFY themeNameChanged)
    Q_PROPERTY(int startPage READ startPage WRITE setStartPage NOTIFY startPageChanged)
    Q_PROPERTY(double windowScale READ windowScale WRITE setWindowScale NOTIFY windowScaleChanged)
    Q_PROPERTY(bool notifications READ notifications WRITE setNotifications NOTIFY notificationsChanged)
    Q_PROPERTY(int reminderIndex READ reminderIndex WRITE setReminderIndex NOTIFY reminderIndexChanged)

   public:
    explicit SettingsManager(QObject* parent = nullptr);

    QString themeName() const;
    int startPage() const;
    double windowScale() const;
    bool notifications() const;
    int reminderIndex() const;

    Q_INVOKABLE void setThemeName(const QString& name);
    Q_INVOKABLE void setStartPage(int page);
    Q_INVOKABLE void setWindowScale(double scale);
    Q_INVOKABLE void setNotifications(bool enabled);
    Q_INVOKABLE void setReminderIndex(int index);
    Q_INVOKABLE void resetToDefaults();

    void loadSettings();
    void saveSettings();

   signals:
    void themeNameChanged();
    void startPageChanged();
    void windowScaleChanged();
    void notificationsChanged();
    void reminderIndexChanged();

   private:
    QString m_themeName = "light";
    int m_startPage = 0;
    double m_windowScale = 1.0;
    bool m_notifications = true;
    int m_reminderIndex = 1;

    QString getSettingsFilePath() const;
};
