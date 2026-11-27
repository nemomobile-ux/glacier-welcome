#include "timezonesmodel.h"

#include <QTimeZone>

TimeZonesModel::TimeZonesModel(QObject* parent)
    : QAbstractListModel(parent)
{
    const auto ids = QTimeZone::availableTimeZoneIds();
    for (const QByteArray& id : ids) {
        m_allZones.append(QString::fromUtf8(id));
    }
    m_allZones.sort();
    m_zones = m_allZones;
}

int TimeZonesModel::rowCount(const QModelIndex& parent) const
{
    if (parent.isValid()) {
        return 0;
    }
    return m_zones.count();
}

QVariant TimeZonesModel::data(const QModelIndex& index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_zones.count()) {
        return QVariant();
    }

    if (role == NameRole || role == Qt::DisplayRole) {
        return m_zones.at(index.row());
    }

    return QVariant();
}

QHash<int, QByteArray> TimeZonesModel::roleNames() const
{
    QHash<int, QByteArray> roles;
    roles[NameRole] = "name";
    return roles;
}

void TimeZonesModel::search(const QString& searchString)
{
    beginResetModel();
    if (searchString.isEmpty()) {
        m_zones = m_allZones;
    } else {
        m_zones.clear();
        for (const QString& zone : m_allZones) {
            if (zone.contains(searchString, Qt::CaseInsensitive)) {
                m_zones.append(zone);
            }
        }
    }
    endResetModel();
}
