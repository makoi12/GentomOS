#pragma once
#include <QAbstractListModel>
#include <QList>

struct DesktopApp {
    QString id;
    QString name;
    QString exec;
    QString icon;
    QString categoryGroup;
    bool terminal = false;
};

class AppModel : public QAbstractListModel {
    Q_OBJECT
    Q_PROPERTY(QString filter READ filter WRITE setFilter NOTIFY filterChanged)
    Q_PROPERTY(QString category READ category WRITE setCategory NOTIFY categoryChanged)
    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)
public:
    enum Roles { IdRole = Qt::UserRole + 1, NameRole, IconRole, ExecRole, CategoryRole, TerminalRole };

    explicit AppModel(QObject *parent = nullptr);
    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    QString filter() const { return m_filter; }
    QString category() const { return m_category; }
    void setFilter(const QString &f);
    void setCategory(const QString &c);

    Q_INVOKABLE void reload();
    Q_INVOKABLE void launch(const QString &execCmd, bool terminal = false);
    Q_INVOKABLE void launchFirst();

signals:
    void filterChanged();
    void categoryChanged();
    void countChanged();

private:
    static QString mapCategory(const QString &rawCats);
    void applyFilter();
    QList<DesktopApp> m_allApps;
    QList<DesktopApp> m_filteredApps;
    QString m_filter;
    QString m_category = QStringLiteral("All");
};
