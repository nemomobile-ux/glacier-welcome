/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "helperservice.h"

#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusMessage>
#include <QDebug>

HelperService::HelperService(SetupHelper* helper, QObject* parent)
    : QObject(parent)
    , m_helper(helper)
{
    m_idleTimer.setInterval(60 * 1000);
    m_idleTimer.setSingleShot(true);
    connect(&m_idleTimer, &QTimer::timeout, qApp, &QCoreApplication::quit);
    m_idleTimer.start();
}

QVariantMap HelperService::Status()
{
    m_idleTimer.start();
    const StorageInfo storage = m_helper->storageInfo();
    QVariantMap status;
    status.insert(QStringLiteral("canExpand"), storage.canExpand && !m_helper->setupDone());
    status.insert(QStringLiteral("rootSize"), storage.rootSize);
    status.insert(QStringLiteral("freeSize"), storage.freeSize);
    status.insert(QStringLiteral("accountNeeded"), m_helper->accountNeeded());
    status.insert(QStringLiteral("restartNeeded"), m_helper->restartNeeded());
    return status;
}

QString HelperService::ExpandStorage()
{
    const QString error = m_helper->expandStorage();
    qInfo() << "Expand storage:" << error;
    m_idleTimer.start();
    return error;
}

QString HelperService::CreateAccount(const QString& name, const QString& password, bool removeFiles)
{
    const QString error = m_helper->createAccount(name, password, removeFiles);
    qInfo() << "Create account:" << error;
    m_idleTimer.start();
    return error;
}

QString HelperService::FinishSetup()
{
    m_idleTimer.start();
    return m_helper->finishSetup();
}

QString HelperService::RemoveDefaultAccount()
{
    const QDBusReply<uint> callerUid = connection().interface()->serviceUid(message().service());
    if (!callerUid.isValid()) {
        return QStringLiteral("wrong-caller");
    }
    const QString error = m_helper->removeDefaultAccount(callerUid.value());
    qInfo() << "Remove the default account:" << error;
    m_idleTimer.start();
    return error;
}

QString HelperService::Restart()
{
    m_idleTimer.start();
    return m_helper->restart();
}
