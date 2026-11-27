#ifndef TIMEZONESMODEL_H
#define TIMEZONESMODEL_H

#include <QAbstractListModel>
#include <QByteArray>
#include <QStringList>

class TimeZonesModel : public QAbstractListModel {
    Q_OBJECT
public:
    enum Roles {
        NameRole = Qt::UserRole + 1
    };

    explicit TimeZonesModel(QObject* parent = nullptr);

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    Q_INVOKABLE void search(const QString& searchString);

private:
    QStringList m_allZones;
    QStringList m_zones;
};

#endif // TIMEZONESMODEL_H
