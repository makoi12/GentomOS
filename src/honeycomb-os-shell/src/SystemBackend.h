#pragma once
#include <QObject>
#include <QTimer>
#include <QSettings>
#include <QStringList>

class SystemBackend : public QObject {
    Q_OBJECT
    Q_PROPERTY(int volume READ volume NOTIFY statsChanged)
    Q_PROPERTY(bool muted READ muted NOTIFY statsChanged)
    Q_PROPERTY(int brightness READ brightness NOTIFY statsChanged)
    Q_PROPERTY(bool hasBacklight READ hasBacklight CONSTANT)
    Q_PROPERTY(bool hasBattery READ hasBattery NOTIFY statsChanged)
    Q_PROPERTY(int battery READ battery NOTIFY statsChanged)
    Q_PROPERTY(bool charging READ charging NOTIFY statsChanged)
    Q_PROPERTY(int cpuPercent READ cpuPercent NOTIFY statsChanged)
    Q_PROPERTY(int memPercent READ memPercent NOTIFY statsChanged)
    Q_PROPERTY(QString networkName READ networkName NOTIFY statsChanged)
    Q_PROPERTY(bool wifiEnabled READ wifiEnabled NOTIFY statsChanged)
    Q_PROPERTY(bool bluetoothEnabled READ bluetoothEnabled NOTIFY statsChanged)
    Q_PROPERTY(QString keyboardLayout READ keyboardLayout NOTIFY statsChanged)

    Q_PROPERTY(bool showHoneycombGrid READ showHoneycombGrid WRITE setShowHoneycombGrid NOTIFY appearanceChanged)
    Q_PROPERTY(double glassOpacity READ glassOpacity WRITE setGlassOpacity NOTIFY appearanceChanged)
    Q_PROPERTY(bool darkMode READ darkMode WRITE setDarkMode NOTIFY appearanceChanged)
    Q_PROPERTY(QString accentColor READ accentColor WRITE setAccentColor NOTIFY appearanceChanged)
    Q_PROPERTY(QString wallpaperPath READ wallpaperPath WRITE setWallpaperPath NOTIFY appearanceChanged)
    Q_PROPERTY(int dockIconSize READ dockIconSize WRITE setDockIconSize NOTIFY appearanceChanged)
    Q_PROPERTY(QStringList availableWallpapers READ availableWallpapers CONSTANT)

public:
    explicit SystemBackend(QObject *parent = nullptr);

    int volume() const { return m_volume; }
    bool muted() const { return m_muted; }
    int brightness() const { return m_brightness; }
    bool hasBacklight() const { return !m_backlightPath.isEmpty(); }
    bool hasBattery() const { return m_hasBattery; }
    int battery() const { return m_battery; }
    bool charging() const { return m_charging; }
    int cpuPercent() const { return m_cpuPercent; }
    int memPercent() const { return m_memPercent; }
    QString networkName() const { return m_networkName; }
    bool wifiEnabled() const { return m_wifiEnabled; }
    bool bluetoothEnabled() const { return m_bluetoothEnabled; }
    QString keyboardLayout() const { return m_keyboardLayout; }

    bool showHoneycombGrid() const { return m_showGrid; }
    double glassOpacity() const { return m_glassOpacity; }
    bool darkMode() const { return m_darkMode; }
    QString accentColor() const { return m_accentColor; }
    QString wallpaperPath() const { return m_wallpaperPath; }
    int dockIconSize() const { return m_dockIconSize; }
    QStringList availableWallpapers() const { return m_wallpapers; }

    void setShowHoneycombGrid(bool v);
    void setGlassOpacity(double v);
    void setDarkMode(bool v);
    void setAccentColor(const QString &c);
    void setWallpaperPath(const QString &p);
    void setDockIconSize(int s);

    Q_INVOKABLE void setVolume(int percent);
    Q_INVOKABLE void toggleMute();
    Q_INVOKABLE void setBrightness(int percent);
    Q_INVOKABLE void toggleWifi();
    Q_INVOKABLE void toggleBluetooth();
    Q_INVOKABLE void toggleKeyboardLayout();
    Q_INVOKABLE void openNetworkSettings();
    Q_INVOKABLE void lockScreen();
    Q_INVOKABLE void logout();
    Q_INVOKABLE void reboot();
    Q_INVOKABLE void poweroff();

signals:
    void statsChanged();
    void appearanceChanged();

private:
    void pollFastStats();
    void pollAsyncProcesses();
    void scanWallpapers();

    QSettings m_settings;
    QTimer m_timer;

    int m_volume = 65;
    bool m_muted = false;
    int m_brightness = 80;
    QString m_backlightPath;
    bool m_hasBattery = false;
    int m_battery = 0;
    bool m_charging = false;
    int m_cpuPercent = 5;
    int m_memPercent = 25;
    QString m_networkName = QStringLiteral("Offline");
    bool m_wifiEnabled = true;
    bool m_bluetoothEnabled = false;
    QString m_keyboardLayout = QStringLiteral("EN");

    bool m_pollingVol = false;
    bool m_pollingNet = false;
    bool m_pollingBt = false;
    bool m_pollingKbd = false;
    qint64 m_prevIdle = 0;
    qint64 m_prevTotal = 0;

    bool m_showGrid = true;
    double m_glassOpacity = 0.62;
    bool m_darkMode = true;
    QString m_accentColor = QStringLiteral("#5AC8FA");
    QString m_wallpaperPath;
    int m_dockIconSize = 44;
    QStringList m_wallpapers;
};
