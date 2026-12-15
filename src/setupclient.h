/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef SETUPCLIENT_H
#define SETUPCLIENT_H

#include <QDBusPendingCall>
#include <QObject>
#include <QVariantList>

class QDBusPendingCallWatcher;

// Calls glacier-welcome-helper. When the helper does not answer, all properties stay false and the pages are skipped.
class SetupClient : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(bool canExpand READ canExpand NOTIFY statusChanged)
    Q_PROPERTY(double rootSize READ rootSize NOTIFY statusChanged)
    Q_PROPERTY(double freeSize READ freeSize NOTIFY statusChanged)
    Q_PROPERTY(bool accountNeeded READ accountNeeded NOTIFY statusChanged)
    Q_PROPERTY(bool restartNeeded READ restartNeeded NOTIFY statusChanged)
public:
    explicit SetupClient(QObject* parent = nullptr);

    bool busy() const { return m_busy; }
    bool canExpand() const { return m_canExpand; }
    double rootSize() const { return m_rootSize; }
    double freeSize() const { return m_freeSize; }
    bool accountNeeded() const { return m_accountNeeded; }
    bool restartNeeded() const { return m_restartNeeded; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void expandStorage();
    Q_INVOKABLE void createAccount(const QString& name, const QString& password, bool removeFiles);
    Q_INVOKABLE void finishSetup();
    Q_INVOKABLE void restart();

    Q_INVOKABLE bool isValidName(const QString& name) const;
    Q_INVOKABLE bool isValidPassword(const QString& password) const;

signals:
    void busyChanged();
    void statusChanged();
    // error is empty when the operation succeeded
    void storageExpanded(const QString& error);
    void accountCreated(const QString& error);
    void setupFinished(const QString& error);
    void restartFailed(const QString& error);

private:
    QDBusPendingCallWatcher* call(const QString& method, const QVariantList& arguments = QVariantList());
    QString errorOf(const QDBusPendingCall& reply) const;
    void setBusy(bool busy);

    bool m_busy = false;
    bool m_canExpand = false;
    double m_rootSize = 0;
    double m_freeSize = 0;
    bool m_accountNeeded = false;
    bool m_restartNeeded = false;
};

#endif // SETUPCLIENT_H
