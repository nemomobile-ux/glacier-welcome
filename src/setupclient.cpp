/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "setupclient.h"
#include "accountrules.h"

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDebug>
#include <QVariantMap>

namespace {
// Resizing the file system of a large card can take minutes
const int CallTimeout = 30 * 60 * 1000;
}

SetupClient::SetupClient(QObject* parent)
    : QObject(parent)
{
    refresh();
}

void SetupClient::refresh()
{
    QDBusPendingCallWatcher* watcher = call(QStringLiteral("Status"));
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher* finished) {
        finished->deleteLater();
        const QDBusPendingReply<QVariantMap> reply = *finished;
        if (reply.isError()) {
            qWarning() << "No answer from glacier-welcome-helper:" << reply.error().message();
            return;
        }
        const QVariantMap status = reply.value();
        m_canExpand = status.value(QStringLiteral("canExpand")).toBool();
        m_rootSize = status.value(QStringLiteral("rootSize")).toDouble();
        m_freeSize = status.value(QStringLiteral("freeSize")).toDouble();
        m_accountNeeded = status.value(QStringLiteral("accountNeeded")).toBool();
        m_restartNeeded = status.value(QStringLiteral("restartNeeded")).toBool();
        emit statusChanged();
    });
}

void SetupClient::expandStorage()
{
    setBusy(true);
    QDBusPendingCallWatcher* watcher = call(QStringLiteral("ExpandStorage"));
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher* finished) {
        finished->deleteLater();
        setBusy(false);
        refresh();
        emit storageExpanded(errorOf(*finished));
    });
}

void SetupClient::createAccount(const QString& name, const QString& password, bool removeFiles)
{
    setBusy(true);
    QDBusPendingCallWatcher* watcher = call(QStringLiteral("CreateAccount"), { name, password, removeFiles });
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher* finished) {
        finished->deleteLater();
        setBusy(false);
        const QString error = errorOf(*finished);
        if (error.isEmpty()) {
            m_accountNeeded = false;
            m_restartNeeded = true;
            emit statusChanged();
        }
        emit accountCreated(error);
    });
}

void SetupClient::finishSetup()
{
    setBusy(true);
    QDBusPendingCallWatcher* watcher = call(QStringLiteral("FinishSetup"));
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher* finished) {
        finished->deleteLater();
        setBusy(false);
        emit setupFinished(errorOf(*finished));
    });
}

void SetupClient::restart()
{
    QDBusPendingCallWatcher* watcher = call(QStringLiteral("Restart"));
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher* finished) {
        finished->deleteLater();
        const QString error = errorOf(*finished);
        if (!error.isEmpty()) {
            emit restartFailed(error);
        }
    });
}

bool SetupClient::isValidName(const QString& name) const
{
    return AccountRules::isValidName(name);
}

bool SetupClient::isValidPassword(const QString& password) const
{
    return AccountRules::isValidPassword(password);
}

QDBusPendingCallWatcher* SetupClient::call(const QString& method, const QVariantList& arguments)
{
    QDBusMessage message = QDBusMessage::createMethodCall(QStringLiteral("org.glacier.Welcome"),
        QStringLiteral("/org/glacier/Welcome"), QStringLiteral("org.glacier.Welcome"), method);
    message.setArguments(arguments);
    return new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(message, CallTimeout), this);
}

QString SetupClient::errorOf(const QDBusPendingCall& reply) const
{
    const QDBusPendingReply<QString> error = reply;
    if (error.isError()) {
        qWarning() << "glacier-welcome-helper:" << error.error().message();
        return QStringLiteral("no-answer");
    }
    return error.value();
}

void SetupClient::setBusy(bool busy)
{
    if (m_busy != busy) {
        m_busy = busy;
        emit busyChanged();
    }
}
