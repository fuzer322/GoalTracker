#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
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

    Q_PROPERTY(bool filterActive READ filterActive WRITE setFilterActive NOTIFY filterActiveChanged)
    Q_PROPERTY(bool filterCreated READ filterCreated WRITE setFilterCreated NOTIFY filterCreatedChanged)
    Q_PROPERTY(bool filterCompleted READ filterCompleted WRITE setFilterCompleted NOTIFY filterCompletedChanged)
    Q_PROPERTY(bool filterCancelled READ filterCancelled WRITE setFilterCancelled NOTIFY filterCancelledChanged)
    Q_PROPERTY(bool filterArchived READ filterArchived WRITE setFilterArchived NOTIFY filterArchivedChanged)

    Q_PROPERTY(int windowWidth READ windowWidth WRITE setWindowWidth NOTIFY windowWidthChanged)
    Q_PROPERTY(int windowHeight READ windowHeight WRITE setWindowHeight NOTIFY windowHeightChanged)
    Q_PROPERTY(bool sidebarCollapsed READ sidebarCollapsed WRITE setSidebarCollapsed NOTIFY sidebarCollapsedChanged)

    Q_PROPERTY(QVariantList customThemes READ customThemes NOTIFY customThemesChanged)

   public:
    static SettingsManager* instance() {
        static SettingsManager manager;
        return &manager;
    }

    static SettingsManager* create(QQmlEngine* qmlEngine, QJSEngine* jsEngine) {
        Q_UNUSED(qmlEngine)
        Q_UNUSED(jsEngine)
        SettingsManager* inst = instance();
        QQmlEngine::setObjectOwnership(inst, QQmlEngine::CppOwnership);
        return inst;
    }

    int reminderOffsetMinutes() const {
        static const int offsets[] = {10, 30, 60, 360, 720, 1440, 2880, 10080, 20160};
        return offsets[qBound(0, m_reminderIndex, 8)];
    }

    QString themeName() const;
    int startPage() const;
    double windowScale() const;
    bool notifications() const;
    int reminderIndex() const;

    Q_INVOKABLE void applySystemColorScheme(bool isLight);

    Q_INVOKABLE void setThemeName(const QString& name);
    Q_INVOKABLE void setStartPage(int page);
    Q_INVOKABLE void setWindowScale(double scale);
    Q_INVOKABLE void setNotifications(bool enabled);
    Q_INVOKABLE void setReminderIndex(int index);
    Q_INVOKABLE void resetToDefaults();

    void loadSettings();
    void saveSettings();

    Q_INVOKABLE void setFilterActive(bool value);
    Q_INVOKABLE void setFilterCreated(bool value);
    Q_INVOKABLE void setFilterCompleted(bool value);
    Q_INVOKABLE void setFilterCancelled(bool value);
    Q_INVOKABLE void setFilterArchived(bool value);

    bool filterActive() const;
    bool filterCreated() const;
    bool filterCompleted() const;
    bool filterCancelled() const;
    bool filterArchived() const;

    int windowWidth() const { return m_windowWidth; }
    int windowHeight() const { return m_windowHeight; }
    bool sidebarCollapsed() const { return m_sidebarCollapsed; }

    Q_INVOKABLE void setWindowWidth(int w);
    Q_INVOKABLE void setWindowHeight(int h);
    Q_INVOKABLE void setSidebarCollapsed(bool collapsed);
    Q_INVOKABLE void saveWindowState(int w, int h, bool collapsed);

    QVariantList customThemes() const { return m_customThemes; }
    Q_INVOKABLE bool saveCustomTheme(const QString& oldName, const QString& newName, const QString& backHex,
                                     const QString& surfaceHex, const QString& accentHex);
    Q_INVOKABLE void removeCustomTheme(const QString& name);
    Q_INVOKABLE void openThemesFolder();

   signals:
    void themeNameChanged();
    void startPageChanged();
    void windowScaleChanged();
    void notificationsChanged();
    void reminderIndexChanged();

    void filterActiveChanged();
    void filterCreatedChanged();
    void filterCompletedChanged();
    void filterCancelledChanged();
    void filterArchivedChanged();

    void windowWidthChanged();
    void windowHeightChanged();
    void sidebarCollapsedChanged();

    void customThemesChanged();

   private:
    explicit SettingsManager(QObject* parent = nullptr);

    QString m_themeName = "light";
    int m_startPage = 0;
    double m_windowScale = 1.0;
    bool m_notifications = true;
    int m_reminderIndex = 1;

    bool m_filterActive = true;
    bool m_filterCreated = true;
    bool m_filterCompleted = true;
    bool m_filterCancelled = true;
    bool m_filterArchived = false;

    int m_windowWidth = 960;
    int m_windowHeight = 640;
    bool m_sidebarCollapsed = false;

    QVariantList m_customThemes;
    void loadCustomThemes();

    QString getAppFolder() const;
};
