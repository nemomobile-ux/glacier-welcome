/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef HELPERSERVICE_H
#define HELPERSERVICE_H

#include "setuphelper.h"

#include <QDBusContext>
#include <QObject>
#include <QTimer>
#include <QVariantMap>

// The D-Bus interface of SetupHelper. D-Bus starts the service, and it ends when nobody calls it.
class HelperService : public QObject, protected QDBusContext {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.glacier.Welcome")
public:
    explicit HelperService(SetupHelper* helper, QObject* parent = nullptr);

public slots:
    Q_SCRIPTABLE QVariantMap Status();
    Q_SCRIPTABLE QString ExpandStorage();
    Q_SCRIPTABLE QString CreateAccount(const QString& name, const QString& password, bool removeFiles);
    Q_SCRIPTABLE QString FinishSetup();
    Q_SCRIPTABLE QString RemoveDefaultAccount();
    Q_SCRIPTABLE QString Restart();

private:
    SetupHelper* m_helper;
    QTimer m_idleTimer;
};

#endif // HELPERSERVICE_H
