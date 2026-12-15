/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef SETUPHELPER_H
#define SETUPHELPER_H

#include "commandrunner.h"

#include <QString>
#include <QStringList>

struct StorageInfo {
    QString rootDevice;
    QString diskDevice;
    QString fileSystem;
    int partitionNumber = 0;
    qint64 rootSize = 0;
    qint64 freeSize = 0;
    bool canExpand = false;
};

/*
 * The privileged part of the first-time setup. Each operation checks its own preconditions and returns an error code,
 * or an empty string when it succeeded.
 *
 * The default account runs the wizard, so it cannot be removed at once. createAccount() adds the new account and
 * switches the autologin. The session of the new account calls removeDefaultAccount() after the restart, when lipstick
 * runs. Until then the default account keeps its login. The password of root is locked in the same step, but only when
 * createAccount() has proved that the new account can use sudo with its own password.
 */
class SetupHelper {
public:
    // rootPath is the directory with etc, home and var; only the tests change it.
    explicit SetupHelper(CommandRunner* runner, const QString& rootPath = QString());

    bool setupDone() const;
    bool accountNeeded();
    bool restartNeeded() const;
    StorageInfo storageInfo();

    QString expandStorage();
    QString createAccount(const QString& name, const QString& password);
    QString finishSetup();
    QString removeDefaultAccount(uint callerUid);
    QString restart();

private:
    bool accountExists(const QString& name);
    bool groupExists(const QString& name);
    QString autologinAccount() const;
    bool setAutologinAccount(const QString& name);
    bool writeFile(const QString& path, const QByteArray& content) const;
    QString pendingAccount(bool* sudoWorks = nullptr) const;
    bool sudoWorks(const QString& name, const QString& password);
    void undoCreateAccount(const QString& name);

    CommandRunner* m_runner;
    QString m_setupDonePath;
    QString m_autologinPath;
    QString m_homePath;
    QString m_pendingAccountPath;
    QString m_pendingResizePath;
};

#endif // SETUPHELPER_H
