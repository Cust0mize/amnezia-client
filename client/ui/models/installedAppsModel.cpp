#include "installedAppsModel.h"

#include <QJsonObject>
#include <QtConcurrent>

#ifdef Q_OS_ANDROID
    #include "platforms/android/android_controller.h"
#endif

InstalledAppsModel::InstalledAppsModel(QObject *parent) : QAbstractListModel(parent)
{
    connect(&m_watcher, &QFutureWatcher<QJsonArray>::finished, this, [this]() {
        beginResetModel();
        m_installedApps = m_watcher.result();
        m_selectedAppIndexes.clear();
        endResetModel();

        if (!m_loaded) {
            m_loaded = true;
            emit loadedChanged();
        }

        m_loading = false;
        emit loadingChanged();

        if (m_refreshPending) {
            m_refreshPending = false;
            updateModel(true);
        }
    });
}

bool InstalledAppsModel::isLoading() const
{
    return m_loading;
}

bool InstalledAppsModel::isLoaded() const
{
    return m_loaded;
}

int InstalledAppsModel::rowCount(const QModelIndex &parent) const
{
    Q_UNUSED(parent)
    return m_installedApps.size();
}

QVariant InstalledAppsModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= static_cast<int>(rowCount()))
        return QVariant();

    switch (role) {
    case AppNameRole: {
        auto appName = m_installedApps.at(index.row()).toObject().value("name").toString();
        auto packageName = m_installedApps.at(index.row()).toObject().value("package").toString();
        if (appName.isEmpty()) {
            appName = packageName;
        }
        return appName;
    }
    case AppIconRole: {
        return m_installedApps.at(index.row()).toObject().value("package").toString();
    }
    case PackageNameRole: {
        return m_installedApps.at(index.row()).toObject().value("package");
    }
    case IsAppSelectedRole: {
        return m_selectedAppIndexes.contains(index.row());
    }
    case IsLaunchableRole: {
        return m_installedApps.at(index.row()).toObject().value("launchable").toBool();
    }
    }

    return QVariant();
}

void InstalledAppsModel::selectedStateChanged(const int index, const bool selected)
{
    if (selected) {
        m_selectedAppIndexes.insert(index);
    } else {
        m_selectedAppIndexes.remove(index);
    }
}

void InstalledAppsModel::clearSelection()
{
    if (m_selectedAppIndexes.isEmpty()) {
        return;
    }

    m_selectedAppIndexes.clear();
    if (!m_installedApps.isEmpty()) {
        emit dataChanged(index(0, 0), index(m_installedApps.size() - 1, 0), { IsAppSelectedRole });
    }
}

QVector<QPair<QString, QString>> InstalledAppsModel::getSelectedAppsInfo()
{
    QVector<QPair<QString, QString>> appsInfo;
    for (const auto i : m_selectedAppIndexes) {
        QString packageName = data(index(i, 0), PackageNameRole).toString();
        QString appName = data(index(i, 0), AppNameRole).toString();
        if (appName.isEmpty()) {
            appName = packageName;
        }

        appsInfo.push_back({ appName, packageName });
    }

    clearSelection();
    return appsInfo;
}

void InstalledAppsModel::updateModel(bool force)
{
#ifdef Q_OS_ANDROID
    if (m_loading) {
        if (force) {
            m_refreshPending = true;
        }
        return;
    }

    if (m_loaded && !force) {
        return;
    }

    m_loading = true;
    emit loadingChanged();

    m_watcher.setFuture(QtConcurrent::run([]() {
        return AndroidController::instance()->getAppList();
    }));
#else
    Q_UNUSED(force)
    if (!m_loaded) {
        m_loaded = true;
        emit loadedChanged();
    }
#endif
}

QHash<int, QByteArray> InstalledAppsModel::roleNames() const
{
    QHash<int, QByteArray> roles;
    roles[AppNameRole] = "appName";
    roles[AppIconRole] = "appIcon";
    roles[PackageNameRole] = "packageName";
    roles[IsAppSelectedRole] = "isAppSelected";
    roles[IsLaunchableRole] = "isLaunchable";
    return roles;
}
