/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "commandrunner.h"
#include "helperservice.h"
#include "setuphelper.h"

#include <QCoreApplication>
#include <QDBusConnection>
#include <QDebug>

int main(int argc, char* argv[])
{
    QCoreApplication app(argc, argv);

    ProcessRunner runner;
    SetupHelper helper(&runner);
    HelperService service(&helper);

    QDBusConnection bus = QDBusConnection::systemBus();
    if (!bus.registerObject(QStringLiteral("/org/glacier/Welcome"), &service, QDBusConnection::ExportScriptableSlots)
        || !bus.registerService(QStringLiteral("org.glacier.Welcome"))) {
        qCritical() << "Cannot register on the system bus:" << bus.lastError().message();
        return 1;
    }
    return app.exec();
}
