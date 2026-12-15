/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "setuphelper.h"
#include "accountrules.h"

#include <QDebug>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QSaveFile>

namespace {
const QString DefaultAccount = QStringLiteral("nemo");
const qint64 SectorSize = 512; // lsblk always reports START in units of 512 bytes
const qint64 MinimumFreeSize = 64 * 1024 * 1024;

// Programs, found in the PATH that systemd sets for the service
const QString Btrfs = QStringLiteral("btrfs");
const QString Chpasswd = QStringLiteral("chpasswd");
const QString Findmnt = QStringLiteral("findmnt");
const QString Getent = QStringLiteral("getent");
const QString Growpart = QStringLiteral("growpart");
const QString Id = QStringLiteral("id");
const QString Lsblk = QStringLiteral("lsblk");
const QString Passwd = QStringLiteral("passwd");
const QString Pgrep = QStringLiteral("pgrep");
const QString Resize2fs = QStringLiteral("resize2fs");
const QString Rm = QStringLiteral("rm");
const QString Runuser = QStringLiteral("runuser");
const QString Systemctl = QStringLiteral("systemctl");
const QString Useradd = QStringLiteral("useradd");
const QString Userdel = QStringLiteral("userdel");

// The account name in "ExecStart=-/sbin/agetty --autologin nemo --noclear %I $TERM"
const QRegularExpression AutologinPattern(QStringLiteral("^(ExecStart=\\S*agetty .*--autologin )(\\S+)"),
    QRegularExpression::MultilineOption);
}

SetupHelper::SetupHelper(CommandRunner* runner, const QString& rootPath)
    : m_runner(runner)
    , m_setupDonePath(rootPath + QStringLiteral("/etc/glacier/setup.done"))
    , m_autologinPath(rootPath + QStringLiteral("/etc/systemd/system/getty@tty1.service.d/autologin.conf"))
    , m_homePath(rootPath + QStringLiteral("/home/"))
    , m_pendingAccountPath(rootPath + QStringLiteral("/var/lib/glacier-welcome/pending-account"))
    , m_pendingResizePath(rootPath + QStringLiteral("/var/lib/glacier-welcome/pending-resize"))
{
}

bool SetupHelper::setupDone() const
{
    return QFile::exists(m_setupDonePath);
}

bool SetupHelper::accountNeeded()
{
    return !setupDone() && autologinAccount() == DefaultAccount && accountExists(DefaultAccount);
}

bool SetupHelper::restartNeeded() const
{
    const QString account = pendingAccount();
    return !account.isEmpty() && account == autologinAccount();
}

StorageInfo SetupHelper::storageInfo()
{
    StorageInfo info;

    // --nofsroot removes the btrfs subvolume from the source
    const CommandResult mount = m_runner->run(Findmnt,
        { QStringLiteral("--json"), QStringLiteral("--nofsroot"), QStringLiteral("--output"), QStringLiteral("SOURCE,FSTYPE"), QStringLiteral("/") });
    const QJsonObject mountObject = QJsonDocument::fromJson(mount.output).object();
    const QJsonObject root = mountObject.value(QStringLiteral("filesystems")).toArray().first().toObject();
    info.rootDevice = root.value(QStringLiteral("source")).toString();
    info.fileSystem = root.value(QStringLiteral("fstype")).toString();
    if (mount.exitCode != 0 || !info.rootDevice.startsWith(QStringLiteral("/dev/"))) {
        return info;
    }
    if (info.fileSystem != QStringLiteral("ext4") && info.fileSystem != QStringLiteral("btrfs")) {
        return info;
    }

    const CommandResult blocks = m_runner->run(Lsblk,
        { QStringLiteral("--json"), QStringLiteral("--bytes"), QStringLiteral("--output"), QStringLiteral("PATH,TYPE,SIZE,START,PARTN") });
    if (blocks.exitCode != 0) {
        return info;
    }

    const QJsonArray disks = QJsonDocument::fromJson(blocks.output).object().value(QStringLiteral("blockdevices")).toArray();
    for (const QJsonValue& diskValue : disks) {
        const QJsonObject disk = diskValue.toObject();
        const QJsonArray children = disk.value(QStringLiteral("children")).toArray();
        qint64 rootStart = -1;
        qint64 lastStart = -1;
        for (const QJsonValue& childValue : children) {
            const QJsonObject child = childValue.toObject();
            const qint64 start = child.value(QStringLiteral("start")).toInteger(-1);
            lastStart = qMax(lastStart, start);
            // Only a plain partition of a disk: no LUKS, LVM or RAID in between
            if (child.value(QStringLiteral("path")).toString() == info.rootDevice
                && child.value(QStringLiteral("type")).toString() == QStringLiteral("part")) {
                rootStart = start;
                info.rootSize = child.value(QStringLiteral("size")).toInteger();
                info.partitionNumber = child.value(QStringLiteral("partn")).toInt();
            }
        }
        if (rootStart < 0) {
            continue;
        }

        info.diskDevice = disk.value(QStringLiteral("path")).toString();
        if (rootStart == lastStart && info.partitionNumber > 0) {
            const qint64 diskSize = disk.value(QStringLiteral("size")).toInteger();
            info.freeSize = qMax(qint64(0), diskSize - rootStart * SectorSize - info.rootSize);
            info.canExpand = info.freeSize >= MinimumFreeSize || QFile::exists(m_pendingResizePath);
        }
        break;
    }
    return info;
}

QString SetupHelper::expandStorage()
{
    if (setupDone()) {
        return QStringLiteral("setup-done");
    }
    const StorageInfo info = storageInfo();
    if (!info.canExpand) {
        return QStringLiteral("cannot-expand");
    }

    // When only the second step fails, the partition has no free space behind it any more. The file allows a new try.
    if (!writeFile(m_pendingResizePath, "pending\n")) {
        return QStringLiteral("write-failed");
    }

    const CommandResult grow = m_runner->run(Growpart, { info.diskDevice, QString::number(info.partitionNumber) });
    const bool alreadyGrown = grow.exitCode == 1 && grow.output.startsWith("NOCHANGE");
    if (grow.exitCode != 0 && !alreadyGrown) {
        QFile::remove(m_pendingResizePath);
        return QStringLiteral("partition-failed");
    }

    CommandResult resize;
    if (info.fileSystem == QStringLiteral("btrfs")) {
        resize = m_runner->run(Btrfs,
            { QStringLiteral("filesystem"), QStringLiteral("resize"), QStringLiteral("max"), QStringLiteral("/") });
    } else {
        resize = m_runner->run(Resize2fs, { info.rootDevice });
    }
    if (resize.exitCode != 0) {
        return QStringLiteral("resize-failed");
    }

    QFile::remove(m_pendingResizePath);
    return QString();
}

QString SetupHelper::createAccount(const QString& name, const QString& password)
{
    if (setupDone()) {
        return QStringLiteral("setup-done");
    }
    if (!AccountRules::isValidName(name)) {
        return QStringLiteral("invalid-name");
    }
    if (!AccountRules::isValidPassword(password)) {
        return QStringLiteral("invalid-password");
    }
    if (!accountNeeded()) {
        return QStringLiteral("no-default-account");
    }
    if (accountExists(name) || groupExists(name) || QFileInfo::exists(m_homePath + name)) {
        return QStringLiteral("name-taken");
    }

    // The image decides which groups the user of the phone needs, so take them from the default account.
    const CommandResult allGroups = m_runner->run(Id, { QStringLiteral("-Gn"), DefaultAccount });
    QStringList groups = QString::fromUtf8(allGroups.output).simplified().split(QLatin1Char(' '), Qt::SkipEmptyParts);
    groups.removeAll(DefaultAccount);
    // Without wheel the new session could not call this helper.
    if (allGroups.exitCode != 0 || !groups.contains(QStringLiteral("wheel"))) {
        return QStringLiteral("no-groups");
    }

    const CommandResult add = m_runner->run(Useradd,
        { QStringLiteral("--create-home"), QStringLiteral("--shell"), QStringLiteral("/bin/bash"),
            QStringLiteral("--groups"), groups.join(QLatin1Char(',')), name });
    if (add.exitCode != 0) {
        return QStringLiteral("account-failed");
    }

    const QByteArray passwordLine = name.toUtf8() + ':' + password.toUtf8() + '\n';
    if (m_runner->run(Chpasswd, { }, passwordLine).exitCode != 0) {
        undoCreateAccount(name);
        return QStringLiteral("password-failed");
    }

    QJsonObject pending;
    pending.insert(QStringLiteral("account"), name);
    pending.insert(QStringLiteral("sudoWorks"), sudoWorks(name, password));
    if (!writeFile(m_pendingAccountPath, QJsonDocument(pending).toJson()) || !setAutologinAccount(name)) {
        undoCreateAccount(name);
        return QStringLiteral("write-failed");
    }
    return QString();
}

QString SetupHelper::finishSetup()
{
    if (!writeFile(m_setupDonePath, "done\n")) {
        return QStringLiteral("write-failed");
    }
    return QString();
}

QString SetupHelper::removeDefaultAccount(uint callerUid)
{
    bool canUseSudo = false;
    const QString account = pendingAccount(&canUseSudo);
    if (account.isEmpty()) {
        return QStringLiteral("nothing-pending");
    }
    if (account == DefaultAccount || autologinAccount() != account) {
        return QStringLiteral("not-switched");
    }

    // A call from the session of the new account is the proof that its login works.
    const CommandResult uid = m_runner->run(Id, { QStringLiteral("-u"), account });
    if (uid.exitCode != 0 || uid.output.trimmed() != QByteArray::number(callerUid)) {
        return QStringLiteral("wrong-caller");
    }
    const CommandResult status = m_runner->run(Passwd, { QStringLiteral("--status"), account });
    const QList<QByteArray> statusFields = status.output.simplified().split(' ');
    if (status.exitCode != 0 || statusFields.size() < 2 || !statusFields.at(1).startsWith('P')) {
        return QStringLiteral("no-password");
    }

    if (accountExists(DefaultAccount)) {
        // pgrep ends with 1 when no process matches
        if (m_runner->run(Pgrep, { QStringLiteral("--uid"), DefaultAccount }).exitCode != 1) {
            return QStringLiteral("account-in-use");
        }

        m_runner->run(Userdel, { QStringLiteral("--remove"), DefaultAccount });
        // userdel also reports an error when it removed the account, but not its files
        if (accountExists(DefaultAccount)) {
            return QStringLiteral("account-failed");
        }
    }

    // A later account can get the same UID; it must not get files that userdel left.
    const QString home = m_homePath + DefaultAccount;
    if (QFileInfo::exists(home)
        && m_runner->run(Rm, { QStringLiteral("--recursive"), QStringLiteral("--force"), QStringLiteral("--one-file-system"), home }).exitCode != 0) {
        return QStringLiteral("files-failed");
    }

    // Without a working sudo, the password of root is the only way to administrate the device.
    if (!canUseSudo) {
        qWarning() << "The new account can't use sudo: the password of root stays";
    } else if (m_runner->run(Passwd, { QStringLiteral("--lock"), QStringLiteral("root") }).exitCode != 0) {
        return QStringLiteral("root-failed");
    }

    QFile::remove(m_pendingAccountPath);
    return QString();
}

QString SetupHelper::restart()
{
    if (!setupDone() || !restartNeeded()) {
        return QStringLiteral("no-restart-needed");
    }
    if (m_runner->run(Systemctl, { QStringLiteral("reboot") }).exitCode != 0) {
        return QStringLiteral("restart-failed");
    }
    return QString();
}

bool SetupHelper::accountExists(const QString& name)
{
    // getent ends with 2 for an unknown name; treat any other error as "exists", so that nothing is overwritten
    return m_runner->run(Getent, { QStringLiteral("passwd"), name }).exitCode != 2;
}

bool SetupHelper::groupExists(const QString& name)
{
    return m_runner->run(Getent, { QStringLiteral("group"), name }).exitCode != 2;
}

QString SetupHelper::autologinAccount() const
{
    QFile file(m_autologinPath);
    if (!file.open(QIODevice::ReadOnly)) {
        return QString();
    }
    return AutologinPattern.match(QString::fromUtf8(file.readAll())).captured(2);
}

bool SetupHelper::setAutologinAccount(const QString& name)
{
    QFile file(m_autologinPath);
    if (!file.open(QIODevice::ReadOnly)) {
        return false;
    }
    QString content = QString::fromUtf8(file.readAll());
    const QRegularExpressionMatch match = AutologinPattern.match(content);
    if (!match.hasMatch()) {
        return false;
    }
    content.replace(match.capturedStart(2), match.capturedLength(2), name);
    return writeFile(m_autologinPath, content.toUtf8());
}

bool SetupHelper::writeFile(const QString& path, const QByteArray& content) const
{
    if (!QDir().mkpath(QFileInfo(path).path())) {
        return false;
    }
    // QSaveFile replaces the file in one step, so a power loss leaves the old or the new content
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly)) {
        qWarning() << "Cannot write" << path << file.errorString();
        return false;
    }
    file.write(content);
    file.setPermissions(QFile::ReadOwner | QFile::WriteOwner | QFile::ReadGroup | QFile::ReadOther);
    return file.commit();
}

QString SetupHelper::pendingAccount(bool* sudoWorks) const
{
    QFile file(m_pendingAccountPath);
    if (!file.open(QIODevice::ReadOnly)) {
        return QString();
    }
    const QJsonObject pending = QJsonDocument::fromJson(file.readAll()).object();
    const QString account = pending.value(QStringLiteral("account")).toString();
    if (!AccountRules::isValidName(account)) {
        return QString();
    }
    if (sudoWorks) {
        *sudoWorks = pending.value(QStringLiteral("sudoWorks")).toBool(false);
    }
    return account;
}

bool SetupHelper::sudoWorks(const QString& name, const QString& password)
{
    // openSUSE asks for the password of root by default (targetpw), so membership in wheel proves nothing: try it.
    const CommandResult result = m_runner->run(Runuser,
        { QStringLiteral("--user"), name, QStringLiteral("--"), QStringLiteral("sudo"), QStringLiteral("--reset-timestamp"),
            QStringLiteral("--stdin"), QStringLiteral("--prompt="), QStringLiteral("id"), QStringLiteral("-u") },
        password.toUtf8() + '\n');
    return result.exitCode == 0 && result.output.trimmed() == "0";
}

void SetupHelper::undoCreateAccount(const QString& name)
{
    QFile::remove(m_pendingAccountPath);
    m_runner->run(Userdel, { QStringLiteral("--remove"), name });
}
