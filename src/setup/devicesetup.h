/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef DEVICESETUP_H
#define DEVICESETUP_H

#include "commandrunner.h"

#include <QDateTime>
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
 * The steps of the first-time setup that change the system. They need root and run before the first session starts, so
 * the default account is not in use and can be replaced at once. Each step checks its own preconditions and returns an
 * error code, or an empty string when it succeeded.
 *
 * A failure must leave one account that can log in: the default account is removed last, and the password of root is
 * locked only when the new account can use sudo with its own password.
 */
class DeviceSetup {
public:
    // rootPath is the directory with etc, home and var; only the tests change it.
    explicit DeviceSetup(CommandRunner* runner, const QString& rootPath = QString());

    bool setupDone() const;
    bool accountNeeded();
    StorageInfo storageInfo();

    QString expandStorage();
    QString createAccount(const QString& name, const QString& password);
    // Also restarts the device; "restart-failed" means the setup is done, but the restart was refused
    QString finishSetup();
    QString timeZone();
    QString setTimeZone(const QString& zone);
    // locale is a name like "de_DE"; the system and new accounts use it with UTF-8
    QString setLanguage(const QString& locale);
    QString setDateTime(const QDateTime& dateTime);

private:
    bool accountExists(const QString& name);
    bool groupExists(const QString& name);
    QString addAccount(const QString& name, const QString& password, const QStringList& groups);
    // The account that the session on tty1 starts for
    QString sessionAccount();
    bool setSessionAccount(const QString& name);
    bool writeFile(const QString& path, const QByteArray& content) const;
    bool replaceLink(const QString& path, const QString& target) const;
    bool sudoWorks(const QString& name, const QString& password);
    void undoCreateAccount(const QString& name);
    QString removeDefaultAccount();

    CommandRunner* m_runner;
    QString m_setupDonePath;
    QString m_sessionDropInPath;
    QString m_homePath;
    QString m_timedSettingsPath;
    QString m_timedZonePath;
    QString m_systemZonePath;
    QString m_pendingResizePath;
};

#endif // DEVICESETUP_H
