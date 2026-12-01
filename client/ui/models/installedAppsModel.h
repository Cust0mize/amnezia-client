#ifndef INSTALLEDAPPSMODEL_H
#define INSTALLEDAPPSMODEL_H

#include <QAbstractListModel>
#include <QFutureWatcher>
#include <QJsonArray>
#include <QSet>

class InstalledAppsModel : public QAbstractListModel
{
    Q_OBJECT

    Q_PROPERTY(bool loading READ isLoading NOTIFY loadingChanged)
    Q_PROPERTY(bool loaded READ isLoaded NOTIFY loadedChanged)

public:
    enum Roles {
        AppNameRole = Qt::UserRole + 1,
        PackageNameRole,
        AppIconRole,
        IsAppSelectedRole,
        IsLaunchableRole
    };

    explicit InstalledAppsModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;

    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;

    bool isLoading() const;
    bool isLoaded() const;

public slots:
    void selectedStateChanged(const int index, const bool selected);
    void clearSelection();
    QVector<QPair<QString, QString>> getSelectedAppsInfo();

    void updateModel(bool force = false);

signals:
    void loadingChanged();
    void loadedChanged();

protected:
    QHash<int, QByteArray> roleNames() const override;

private:
    QJsonArray m_installedApps;
    QSet<int> m_selectedAppIndexes;
    QFutureWatcher<QJsonArray> m_watcher;
    bool m_loading = false;
    bool m_loaded = false;
    bool m_refreshPending = false;
};

#endif // INSTALLEDAPPSMODEL_H
