/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "devicesetup.h"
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
#include <cstdio>

namespace {
const QString DefaultAccount = QStringLiteral("nemo");
const qint64 SectorSize = 512; // lsblk always reports START in units of 512 bytes
const qint64 MinimumFreeSize = 64 * 1024 * 1024;

// Programs, found in the PATH that systemd sets for the service
const QString Btrfs = QStringLiteral("btrfs");
const QString Chpasswd = QStringLiteral("chpasswd");
const QString Dsmetool = QStringLiteral("dsmetool");
const QString Findmnt = QStringLiteral("findmnt");
const QString Getent = QStringLiteral("getent");
const QString Growpart = QStringLiteral("growpart");
const QString Id = QStringLiteral("id");
const QString Localectl = QStringLiteral("localectl");
const QString Lsblk = QStringLiteral("lsblk");
const QString Passwd = QStringLiteral("passwd");
const QString Pgrep = QStringLiteral("pgrep");
const QString Resize2fs = QStringLiteral("resize2fs");
const QString Rm = QStringLiteral("rm");
const QString Runuser = QStringLiteral("runuser");
const QString Systemctl = QStringLiteral("systemctl");
const QString Timedatectl = QStringLiteral("timedatectl");
const QString TimedZone = QStringLiteral("/var/lib/timed/localtime");
const QString ZoneDirectory = QStringLiteral("/usr/share/zoneinfo/");
const QString Useradd = QStringLiteral("useradd");
const QString Userdel = QStringLiteral("userdel");
// Starts the session on tty1 (nemo-mobile-session)
const QString SessionUnit = QStringLiteral("start-user-session.service");

}

DeviceSetup::DeviceSetup(CommandRunner* runner, const QString& rootPath)
    : m_runner(runner)
    , m_setupDonePath(rootPath + QStringLiteral("/etc/glacier/setup.done"))
    , m_sessionDropInPath(
          rootPath + QStringLiteral("/etc/systemd/system/start-user-session.service.d/glacier-welcome.conf"))
    , m_homePath(rootPath + QStringLiteral("/home/"))
    , m_timedSettingsPath(rootPath + QStringLiteral("/var/lib/timed/shared_settings/settings.data"))
    , m_timedZonePath(rootPath + TimedZone)
    , m_systemZonePath(rootPath + QStringLiteral("/etc/localtime"))
    , m_pendingResizePath(rootPath + QStringLiteral("/var/lib/glacier-welcome/pending-resize"))
{
}

bool DeviceSetup::setupDone() const
{
    return QFile::exists(m_setupDonePath);
}

bool DeviceSetup::accountNeeded()
{
    return !setupDone() && sessionAccount() == DefaultAccount && accountExists(DefaultAccount);
}

StorageInfo DeviceSetup::storageInfo()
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

    // NAME makes lsblk print the partitions under their disk
    const CommandResult blocks = m_runner->run(Lsblk,
        { QStringLiteral("--json"), QStringLiteral("--bytes"), QStringLiteral("--output"), QStringLiteral("NAME,PATH,TYPE,SIZE,START,PARTN") });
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

QString DeviceSetup::expandStorage()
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

QString DeviceSetup::createAccount(const QString& name, const QString& password)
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
    // users gives the phone's normal rights (calls, Bluetooth), wheel the administration of the device
    if (allGroups.exitCode != 0 || !groups.contains(QStringLiteral("users")) || !groups.contains(QStringLiteral("wheel"))) {
        return QStringLiteral("no-groups");
    }

    const QString error = addAccount(name, password, groups);
    if (!error.isEmpty()) {
        return error;
    }

    const bool canUseSudo = sudoWorks(name, password);
    // systemd has read the unit of the session already, so it must read it again
    if (!setSessionAccount(name) || m_runner->run(Systemctl, { QStringLiteral("daemon-reload") }).exitCode != 0) {
        setSessionAccount(DefaultAccount);
        undoCreateAccount(name);
        return QStringLiteral("write-failed");
    }

    // Without a working sudo, the password of root is the only way to administrate the device.
    if (!canUseSudo) {
        qWarning() << "The new account can't use sudo: the password of root stays";
    } else if (m_runner->run(Passwd, { QStringLiteral("--lock"), QStringLiteral("root") }).exitCode != 0) {
        qWarning() << "The password of root can't be locked";
    }
    return QString();
}

QString DeviceSetup::addAccount(const QString& name, const QString& password, const QStringList& groups)
{
    const CommandResult add = m_runner->run(Useradd,
        { QStringLiteral("--create-home"), QStringLiteral("--shell"), QStringLiteral("/bin/bash"),
            QStringLiteral("--groups"), groups.join(QLatin1Char(',')), name });
    if (add.exitCode != 0) {
        return QStringLiteral("account-failed");
    }

    const QByteArray passwordLine = name.toUtf8() + ':' + password.toUtf8() + '\n';
    if (m_runner->run(Chpasswd, QStringList(), passwordLine).exitCode != 0) {
        undoCreateAccount(name);
        return QStringLiteral("password-failed");
    }
    return QString();
}

QString DeviceSetup::finishSetup()
{
    // This also finishes the work of a setup that was interrupted after createAccount()
    const QString error = removeDefaultAccount();
    if (!error.isEmpty()) {
        return error;
    }
    if (!writeFile(m_setupDonePath, "done\n")) {
        return QStringLiteral("write-failed");
    }
    // The language, the new account and the bigger storage take effect cleanly after a restart. Nemo restarts through
    // DSME; systemd does it when DSME does not run.
    if (m_runner->run(Dsmetool, { QStringLiteral("--reboot") }).exitCode != 0
        && m_runner->run(Systemctl, { QStringLiteral("reboot") }).exitCode != 0) {
        return QStringLiteral("restart-failed");
    }
    return QString();
}

QString DeviceSetup::removeDefaultAccount()
{
    const QString account = sessionAccount();
    if (account == DefaultAccount || !AccountRules::isValidName(account)) {
        return QString(); // The user skipped the account page, or the device has no automatic login
    }

    // The new account must be able to log in before the old one goes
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
    return QString();
}

QString DeviceSetup::timeZone()
{
    // timedatectl does not know the zone when /etc/localtime points to the link of timed
    const QString target = QFileInfo(m_timedZonePath).symLinkTarget();
    if (target.startsWith(ZoneDirectory)) {
        return target.mid(ZoneDirectory.size());
    }
    const CommandResult zone = m_runner->run(Timedatectl,
        { QStringLiteral("show"), QStringLiteral("--property=Timezone"), QStringLiteral("--value") });
    return QString::fromUtf8(zone.output).trimmed();
}

QString DeviceSetup::setLanguage(const QString& locale)
{
    static const QRegularExpression localePattern(QStringLiteral("^[a-z]{2,3}_[A-Z]{2}$"));
    if (!localePattern.match(locale).hasMatch()) {
        return QStringLiteral("language-failed");
    }
    // localed writes /etc/locale.conf and gives the language to the session that starts after the wizard
    const QString lang = QStringLiteral("LANG=") + locale + QStringLiteral(".UTF-8");
    if (m_runner->run(Localectl, { QStringLiteral("set-locale"), lang }).exitCode != 0) {
        return QStringLiteral("language-failed");
    }
    return QString();
}

QString DeviceSetup::setTimeZone(const QString& zone)
{
    // timedatectl checks the name itself; "--" keeps it from reading the name as an option
    if (m_runner->run(Timedatectl, { QStringLiteral("set-timezone"), QStringLiteral("--"), zone }).exitCode != 0) {
        return QStringLiteral("time-failed");
    }

    // timed, which rings the alarms, runs in the session of the user and has its own setting. Its default is
    // Europe/Helsinki, so give it the same zone. The name is safe here, because timedatectl knows it.
    const QByteArray settings = "local_cellular = 0,\nmanual_zone =\n{\n  value = \"" + zone.toUtf8() + "\"\n} .\n";
    // timedatectl has pointed /etc/localtime to the zone. Point it to the link of timed, or a zone that the user chooses
    // in Settings later would not reach other programs.
    if (!writeFile(m_timedSettingsPath, settings) || !replaceLink(m_timedZonePath, ZoneDirectory + zone)
        || !replaceLink(m_systemZonePath, TimedZone)) {
        return QStringLiteral("time-failed");
    }
    return QString();
}

QString DeviceSetup::setDateTime(const QDateTime& dateTime)
{
    if (!dateTime.isValid()) {
        return QStringLiteral("time-failed");
    }
    // systemd refuses to set the time while the synchronization over the network is on. Turn it on again afterwards:
    // the manual time is needed only until the device is online.
    const CommandResult ntp = m_runner->run(Timedatectl,
        { QStringLiteral("show"), QStringLiteral("--property=NTP"), QStringLiteral("--value") });
    const bool synchronized = ntp.output.trimmed() == "yes";
    if (synchronized) {
        m_runner->run(Timedatectl, { QStringLiteral("set-ntp"), QStringLiteral("false") });
    }
    const CommandResult set = m_runner->run(Timedatectl,
        { QStringLiteral("set-time"), dateTime.toString(QStringLiteral("yyyy-MM-dd HH:mm:ss")) });
    if (synchronized) {
        m_runner->run(Timedatectl, { QStringLiteral("set-ntp"), QStringLiteral("true") });
    }
    return set.exitCode == 0 ? QString() : QStringLiteral("time-failed");
}

bool DeviceSetup::accountExists(const QString& name)
{
    // getent ends with 2 for an unknown name; treat any other error as "exists", so that nothing is overwritten
    return m_runner->run(Getent, { QStringLiteral("passwd"), name }).exitCode != 2;
}

bool DeviceSetup::groupExists(const QString& name)
{
    return m_runner->run(Getent, { QStringLiteral("group"), name }).exitCode != 2;
}

QString DeviceSetup::sessionAccount()
{
    const CommandResult user = m_runner->run(Systemctl,
        { QStringLiteral("show"), QStringLiteral("--property=User"), QStringLiteral("--value"), SessionUnit });
    return user.exitCode == 0 ? QString::fromUtf8(user.output).trimmed() : QString();
}

bool DeviceSetup::setSessionAccount(const QString& name)
{
    // Without the drop-in the unit starts the session of the default account
    if (name == DefaultAccount) {
        return !QFileInfo::exists(m_sessionDropInPath) || QFile::remove(m_sessionDropInPath);
    }
    return writeFile(m_sessionDropInPath, "[Service]\nUser=" + name.toUtf8() + '\n');
}

bool DeviceSetup::writeFile(const QString& path, const QByteArray& content) const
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

bool DeviceSetup::replaceLink(const QString& path, const QString& target) const
{
    // Renaming replaces the link in one step, so there is a valid time zone at any moment
    const QString newLink = path + QStringLiteral(".new");
    QFile::remove(newLink);
    if (!QFile::link(target, newLink)
        || std::rename(QFile::encodeName(newLink).constData(), QFile::encodeName(path).constData()) != 0) {
        qWarning() << "Cannot link" << path << "to" << target;
        QFile::remove(newLink);
        return false;
    }
    return true;
}

bool DeviceSetup::sudoWorks(const QString& name, const QString& password)
{
    // openSUSE asks for the password of root by default (targetpw), so membership in wheel proves nothing: try it.
    const CommandResult result = m_runner->run(Runuser,
        { QStringLiteral("--user"), name, QStringLiteral("--"), QStringLiteral("sudo"), QStringLiteral("--reset-timestamp"),
            QStringLiteral("--stdin"), QStringLiteral("--prompt="), QStringLiteral("id"), QStringLiteral("-u") },
        password.toUtf8() + '\n');
    return result.exitCode == 0 && result.output.trimmed() == "0";
}

void DeviceSetup::undoCreateAccount(const QString& name)
{
    m_runner->run(Userdel, { QStringLiteral("--remove"), name });
}
