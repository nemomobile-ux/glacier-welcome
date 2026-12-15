/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "accountrules.h"
#include "fakerunner.h"
#include "setuphelper.h"

#include <QDir>
#include <QFile>
#include <QTemporaryDir>
#include <QTest>

namespace {
const QByteArray Autologin = "[Service]\nExecStart=\nExecStart=-/sbin/agetty --autologin nemo --noclear %I $TERM\n";
const QString Password = "correct horse";
const uint NewAccountUid = 1002;

// One disk: an EFI partition, the root partition, and optionally a partition behind it
QByteArray blockDevices(const QByteArray& diskSize, const QByteArray& lastPartition = QByteArray())
{
    return "{\"blockdevices\": [{\"path\":\"/dev/zram0\",\"type\":\"disk\",\"size\":1000,\"start\":null,\"partn\":null},"
           "{\"path\":\"/dev/mmcblk0\",\"type\":\"disk\",\"size\":"
        + diskSize
        + ",\"start\":null,\"partn\":null,\"children\":["
          "{\"path\":\"/dev/mmcblk0p1\",\"type\":\"part\",\"size\":16777216,\"start\":8192,\"partn\":1},"
          "{\"path\":\"/dev/mmcblk0p3\",\"type\":\"part\",\"size\":4000000000,\"start\":40960,\"partn\":3}"
        + lastPartition + "]}]}";
}

QByteArray rootMount(const QByteArray& source, const QByteArray& fileSystem)
{
    return "{\"filesystems\": [{\"source\":\"" + source + "\",\"fstype\":\"" + fileSystem + "\"}]}";
}
}

class TestSetupHelper : public QObject {
    Q_OBJECT

private:
    QTemporaryDir* m_root = nullptr;
    FakeRunner* m_runner = nullptr;
    SetupHelper* m_helper = nullptr;

    QString path(const QString& name) const { return m_root->path() + name; }
    QString autologinPath() const { return path("/etc/systemd/system/getty@tty1.service.d/autologin.conf"); }

    QByteArray read(const QString& name) const
    {
        QFile file(name);
        return file.open(QIODevice::ReadOnly) ? file.readAll() : QByteArray();
    }

    void write(const QString& name, const QByteArray& content) const
    {
        QFile file(name);
        QVERIFY(file.open(QIODevice::WriteOnly));
        file.write(content);
    }

private slots:
    void init()
    {
        m_root = new QTemporaryDir;
        QVERIFY(m_root->isValid());
        QVERIFY(QDir().mkpath(path("/etc/systemd/system/getty@tty1.service.d")));
        QVERIFY(QDir().mkpath(path("/home/nemo")));
        write(autologinPath(), Autologin);
        m_runner = new FakeRunner;
        m_runner->mounts = rootMount("/dev/mmcblk0p3", "ext4");
        m_runner->blocks = blockDevices("32000000000");
        m_helper = new SetupHelper(m_runner, m_root->path());
    }

    void cleanup()
    {
        delete m_helper;
        delete m_runner;
        delete m_root;
    }

    void accountName_data()
    {
        QTest::addColumn<QString>("name");
        QTest::addColumn<bool>("valid");
        QTest::newRow("plain") << "jana" << true;
        QTest::newRow("digits and signs") << "jana_2-x" << true;
        QTest::newRow("31 characters") << QString(31, 'a') << true;
        QTest::newRow("empty") << "" << false;
        QTest::newRow("32 characters") << QString(32, 'a') << false;
        QTest::newRow("upper case") << "Jana" << false;
        QTest::newRow("digit first") << "1jana" << false;
        QTest::newRow("option") << "-r" << false;
        QTest::newRow("path") << "../root" << false;
        QTest::newRow("space") << "ja na" << false;
        QTest::newRow("colon") << "jana:x" << false;
        QTest::newRow("comma") << "jana,root" << false;
        QTest::newRow("shell") << "jana;reboot" << false;
        QTest::newRow("final newline") << "jana\n"
                                       << false;
        QTest::newRow("not ASCII") << QString::fromUtf8("janá") << false;
    }

    void accountName()
    {
        QFETCH(QString, name);
        QFETCH(bool, valid);
        QCOMPARE(AccountRules::isValidName(name), valid);
        if (!valid) {
            QCOMPARE(m_helper->createAccount(name, Password), QString("invalid-name"));
            QVERIFY(m_runner->commands.isEmpty());
        }
    }

    void password_data()
    {
        QTest::addColumn<QString>("password");
        QTest::addColumn<bool>("valid");
        QTest::newRow("8 characters") << "12345678" << true;
        QTest::newRow("colon and spaces") << "a:b c d e" << true;
        QTest::newRow("not ASCII") << QString::fromUtf8("žluťoučký") << true;
        QTest::newRow("7 characters") << "1234567" << false;
        QTest::newRow("129 characters") << QString(129, 'a') << false;
        QTest::newRow("second line for chpasswd") << "12345678\nroot:12345678" << false;
    }

    void password()
    {
        QFETCH(QString, password);
        QFETCH(bool, valid);
        QCOMPARE(AccountRules::isValidPassword(password), valid);
        if (!valid) {
            QCOMPARE(m_helper->createAccount("jana", password), QString("invalid-password"));
            QVERIFY(m_runner->commands.isEmpty());
        }
    }

    void createAccount()
    {
        QVERIFY(m_helper->accountNeeded());
        QCOMPARE(m_helper->createAccount("jana", Password), QString());
        QCOMPARE(m_runner->commands,
            QStringList({ "useradd --create-home --shell /bin/bash --groups wheel,video,users jana", "chpasswd" }));
        QCOMPARE(m_runner->input, QByteArray("jana:correct horse\n"));
        QCOMPARE(read(autologinPath()), QByteArray(Autologin).replace("nemo", "jana"));
        QVERIFY(m_helper->restartNeeded());
        QVERIFY(!m_helper->accountNeeded());
        QCOMPARE(m_helper->createAccount("petr", Password), QString("no-default-account"));
    }

    void createAccountRefused()
    {
        QCOMPARE(m_helper->createAccount("root", Password), QString("name-taken"));
        QCOMPARE(m_helper->createAccount("nemo", Password), QString("name-taken"));
        QCOMPARE(m_helper->createAccount("video", Password), QString("name-taken"));
        QVERIFY(QDir().mkpath(path("/home/jana")));
        QCOMPARE(m_helper->createAccount("jana", Password), QString("name-taken"));

        m_runner->defaultGroups = "nemo users\n";
        QCOMPARE(m_helper->createAccount("petr", Password), QString("no-groups"));

        write(autologinPath(), "[Service]\nExecStart=/usr/bin/something-else\n");
        QCOMPARE(m_helper->createAccount("petr", Password), QString("no-default-account"));
        QVERIFY(m_runner->commands.isEmpty());
    }

    void createAccountFails_data()
    {
        QTest::addColumn<QString>("program");
        QTest::addColumn<QString>("error");
        QTest::addColumn<bool>("undone");
        QTest::newRow("useradd") << "useradd" << "account-failed" << false;
        QTest::newRow("chpasswd") << "chpasswd" << "password-failed" << true;
    }

    void createAccountFails()
    {
        QFETCH(QString, program);
        QFETCH(QString, error);
        QFETCH(bool, undone);
        m_runner->results[program] = { 1, QByteArray() };
        QCOMPARE(m_helper->createAccount("jana", Password), error);
        QCOMPARE(m_runner->commands.last() == "userdel --remove jana", undone);
        // The default account still logs in
        QCOMPARE(m_runner->accounts, QStringList({ "root", "nemo" }));
        QCOMPARE(read(autologinPath()), Autologin);
        QVERIFY(m_helper->accountNeeded());
        QVERIFY(!m_helper->restartNeeded());
    }

    void createAccountCannotWrite()
    {
        // A file in place of the directory
        QVERIFY(QDir().mkpath(path("/var/lib")));
        write(path("/var/lib/glacier-welcome"), "");
        QCOMPARE(m_helper->createAccount("jana", Password), QString("write-failed"));
        QCOMPARE(m_runner->accounts, QStringList({ "root", "nemo" }));
        QCOMPARE(read(autologinPath()), Autologin);
    }

    void removeDefaultAccount_data()
    {
        QTest::addColumn<int>("sudoExitCode");
        QTest::addColumn<QByteArray>("sudoOutput");
        QTest::addColumn<bool>("rootLocked");
        QTest::newRow("sudo works") << 0 << QByteArray("0\n") << true;
        QTest::newRow("sudo asks for the password of root") << 1 << QByteArray() << false;
        QTest::newRow("sudo gives another user") << 0 << QByteArray("1002\n") << false;
        QTest::newRow("no sudo") << -1 << QByteArray() << false;
    }

    void removeDefaultAccount()
    {
        QFETCH(int, sudoExitCode);
        QFETCH(QByteArray, sudoOutput);
        QFETCH(bool, rootLocked);
        m_runner->sudo = { sudoExitCode, sudoOutput };
        QCOMPARE(m_helper->createAccount("jana", Password), QString());
        QCOMPARE(m_runner->sudoArguments.join(' '), QString("--user jana -- sudo --reset-timestamp --stdin --prompt= id -u"));
        QCOMPARE(m_runner->sudoInput, QByteArray("correct horse\n"));
        // Nothing is locked before the new account has logged in
        QVERIFY(!m_runner->commands.contains("passwd --lock root"));
        QCOMPARE(m_helper->finishSetup(), QString());
        m_runner->commands.clear();

        QCOMPARE(m_helper->removeDefaultAccount(NewAccountUid), QString());
        // The fake userdel leaves the directory, so the helper must delete it
        QStringList expected = { "userdel --remove nemo", "rm --recursive --force --one-file-system " + path("/home/nemo") };
        if (rootLocked) {
            expected << "passwd --lock root";
        }
        QCOMPARE(m_runner->commands, expected);
        QCOMPARE(m_runner->accounts, QStringList({ "root", "jana" }));
        QCOMPARE(m_helper->removeDefaultAccount(NewAccountUid), QString("nothing-pending"));
    }

    void removeDefaultAccountTriesAgain_data()
    {
        QTest::addColumn<QString>("program");
        QTest::addColumn<QString>("error");
        QTest::newRow("files") << "rm" << "files-failed";
        QTest::newRow("root") << "passwd" << "root-failed";
    }

    void removeDefaultAccountTriesAgain()
    {
        QFETCH(QString, program);
        QFETCH(QString, error);
        QCOMPARE(m_helper->createAccount("jana", Password), QString());
        m_runner->results[program] = { 1, QByteArray() };
        QCOMPARE(m_helper->removeDefaultAccount(NewAccountUid), error);
        m_runner->results.clear();
        QCOMPARE(m_helper->removeDefaultAccount(NewAccountUid), QString());
        QCOMPARE(m_runner->commands.last(), QString("passwd --lock root"));
    }

    void removeDefaultAccountRefused()
    {
        QCOMPARE(m_helper->removeDefaultAccount(NewAccountUid), QString("nothing-pending"));
        QCOMPARE(m_helper->createAccount("jana", Password), QString());
        m_runner->commands.clear();

        QCOMPARE(m_helper->removeDefaultAccount(1001), QString("wrong-caller"));

        m_runner->defaultAccountRuns = true;
        QCOMPARE(m_helper->removeDefaultAccount(NewAccountUid), QString("account-in-use"));
        m_runner->defaultAccountRuns = false;

        m_runner->passwordStatus = "jana L 2026-12-15 0 99999 7 -1\n";
        QCOMPARE(m_helper->removeDefaultAccount(NewAccountUid), QString("no-password"));

        write(autologinPath(), Autologin);
        QCOMPARE(m_helper->removeDefaultAccount(NewAccountUid), QString("not-switched"));
        QVERIFY(m_runner->commands.isEmpty());
    }

    void removeDefaultAccountFails()
    {
        QCOMPARE(m_helper->createAccount("jana", Password), QString());
        m_runner->results["userdel"] = { 8, QByteArray() };
        QCOMPARE(m_helper->removeDefaultAccount(NewAccountUid), QString("account-failed"));
        // The next login tries again
        m_runner->results.clear();
        QCOMPARE(m_helper->removeDefaultAccount(NewAccountUid), QString());
    }

    void damagedPendingFile()
    {
        QVERIFY(QDir().mkpath(path("/var/lib/glacier-welcome")));
        write(path("/var/lib/glacier-welcome/pending-account"), "{\"account\": \"-r\"}");
        QCOMPARE(m_helper->removeDefaultAccount(NewAccountUid), QString("nothing-pending"));
    }

    void storage_data()
    {
        QTest::addColumn<QByteArray>("mounts");
        QTest::addColumn<QByteArray>("blocks");
        QTest::addColumn<bool>("canExpand");
        const QByteArray ext4 = rootMount("/dev/mmcblk0p3", "ext4");
        QTest::newRow("ext4") << ext4 << blockDevices("32000000000") << true;
        QTest::newRow("btrfs") << rootMount("/dev/mmcblk0p3", "btrfs") << blockDevices("32000000000") << true;
        QTest::newRow("already expanded") << ext4 << blockDevices("4025000000") << false;
        QTest::newRow("partition behind root") << ext4
                                               << blockDevices("32000000000",
                                                      ",{\"path\":\"/dev/mmcblk0p4\",\"type\":\"part\",\"size\":1000000,"
                                                      "\"start\":9000000,\"partn\":4}")
                                               << false;
        QTest::newRow("other file system") << rootMount("/dev/mmcblk0p3", "xfs") << blockDevices("32000000000") << false;
        QTest::newRow("LUKS") << rootMount("/dev/mapper/root", "ext4") << blockDevices("32000000000") << false;
        QTest::newRow("overlay") << rootMount("overlay", "overlay") << blockDevices("32000000000") << false;
        QTest::newRow("no answer") << QByteArray() << QByteArray() << false;
    }

    void storage()
    {
        QFETCH(QByteArray, mounts);
        QFETCH(QByteArray, blocks);
        QFETCH(bool, canExpand);
        m_runner->mounts = mounts;
        m_runner->blocks = blocks;
        QCOMPARE(m_helper->storageInfo().canExpand, canExpand);
        QCOMPARE(m_helper->expandStorage(), canExpand ? QString() : QString("cannot-expand"));
        QCOMPARE(m_runner->commands.isEmpty(), !canExpand);
    }

    void expandStorage()
    {
        QCOMPARE(m_helper->expandStorage(), QString());
        QCOMPARE(m_runner->commands, QStringList({ "growpart /dev/mmcblk0 3", "resize2fs /dev/mmcblk0p3" }));

        m_runner->commands.clear();
        m_runner->mounts = rootMount("/dev/mmcblk0p3", "btrfs");
        QCOMPARE(m_helper->expandStorage(), QString());
        QCOMPARE(m_runner->commands, QStringList({ "growpart /dev/mmcblk0 3", "btrfs filesystem resize max /" }));
    }

    void expandStorageFails()
    {
        m_runner->results["growpart"] = { 2, "FAILED: no" };
        QCOMPARE(m_helper->expandStorage(), QString("partition-failed"));
        QCOMPARE(m_runner->commands, QStringList({ "growpart /dev/mmcblk0 3" }));

        m_runner->results.clear();
        m_runner->results["resize2fs"] = { 1, QByteArray() };
        QCOMPARE(m_helper->expandStorage(), QString("resize-failed"));

        // The partition is expanded now, but the file system is not: a new try must still be possible
        m_runner->results.clear();
        m_runner->results["growpart"] = { 1, "NOCHANGE: partition 3 is size 1" };
        m_runner->blocks = blockDevices("4025000000");
        QCOMPARE(m_helper->expandStorage(), QString());
        QCOMPARE(m_helper->expandStorage(), QString("cannot-expand"));
    }

    void afterSetup()
    {
        QCOMPARE(m_helper->restart(), QString("no-restart-needed"));
        QCOMPARE(m_helper->finishSetup(), QString());
        QVERIFY(m_helper->setupDone());
        QVERIFY(!m_helper->accountNeeded());
        QCOMPARE(m_helper->createAccount("jana", Password), QString("setup-done"));
        QCOMPARE(m_helper->expandStorage(), QString("setup-done"));
        QCOMPARE(m_helper->restart(), QString("no-restart-needed"));
        QVERIFY(m_runner->commands.isEmpty());
    }

    void restart()
    {
        QCOMPARE(m_helper->createAccount("jana", Password), QString());
        QCOMPARE(m_helper->finishSetup(), QString());
        QCOMPARE(m_helper->restart(), QString());
        QCOMPARE(m_runner->commands.last(), QString("systemctl reboot"));
    }

    void processRunner()
    {
        ProcessRunner runner;
        const CommandResult cat = runner.run("cat", { }, "a:b\n");
        QCOMPARE(cat.exitCode, 0);
        QCOMPARE(cat.output, QByteArray("a:b\n"));
        // No shell reads the arguments
        QCOMPARE(runner.run("echo", { "$HOME;", "`id`" }).output, QByteArray("$HOME; `id`\n"));
        QCOMPARE(runner.run("false", { }).exitCode, 1);
        QCOMPARE(runner.run("/does/not/exist", { }).exitCode, -1);
    }
};

QTEST_GUILESS_MAIN(TestSetupHelper)
#include "tst_setuphelper.moc"
