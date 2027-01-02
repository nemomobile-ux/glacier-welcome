/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef FAKERUNNER_H
#define FAKERUNNER_H

#include "commandrunner.h"
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QMap>
#include <QRegularExpression>

// Records the commands and plays a phone with the accounts in "accounts". It never starts a program.
class FakeRunner : public CommandRunner {
public:
    QStringList commands; // the commands that change something
    QByteArray input; // what chpasswd got
    QStringList accounts = { "root", "nemo" };
    QStringList groups = { "root", "nemo", "users", "wheel", "video" };
    QByteArray defaultGroups = "nemo wheel video users\n";
    QByteArray passwordStatus = "jana P 2026-12-15 0 99999 7 -1\n";
    QByteArray synchronized = "no\n"; // the clock, over the network
    QByteArray mounts;
    QByteArray blocks;
    bool defaultAccountRuns = false;
    CommandResult sudo = { 0, "0\n" };
    QByteArray sudoInput;
    QStringList sudoArguments;
    QByteArray sessionUser = "nemo"; // what systemd has read
    QString sessionDropIn; // systemd reads the user from here at daemon-reload
    QMap<QString, CommandResult> results; // the result of a changing command, by program; the default is success

    QByteArray flatBlocks() const
    {
        QJsonArray flat;
        const QJsonArray disks = QJsonDocument::fromJson(blocks).object().value("blockdevices").toArray();
        for (const QJsonValue& disk : disks) {
            QJsonObject parent = disk.toObject();
            const QJsonArray children = parent.take("children").toArray();
            flat.append(parent);
            for (const QJsonValue& child : children) {
                flat.append(child);
            }
        }
        return QJsonDocument(QJsonObject { { "blockdevices", flat } }).toJson();
    }

    CommandResult run(const QString& program, const QStringList& arguments, const QByteArray& data) override
    {
        if (program == "getent") {
            const QStringList& names = arguments.value(0) == "group" ? groups : accounts;
            return { names.contains(arguments.value(1)) ? 0 : 2, QByteArray() };
        }
        if (program == "id") {
            return { 0, defaultGroups };
        }
        if (program == "passwd" && arguments.value(0) == "--status") {
            return { 0, passwordStatus };
        }
        if (program == "timedatectl" && arguments.value(0) == "show") {
            return { 0, arguments.contains("--property=NTP") ? synchronized : QByteArray("UTC\n") };
        }
        if (program == "pgrep") {
            return { defaultAccountRuns ? 0 : 1, QByteArray() };
        }
        if (program == "runuser") {
            sudoArguments = arguments;
            sudoInput = data;
            return sudo;
        }
        if (program == "systemctl" && arguments.value(0) == "show") {
            return { 0, sessionUser + '\n' };
        }
        if (program == "findmnt") {
            return { 0, mounts };
        }
        if (program == "lsblk") {
            // Like the real lsblk: a tree of disks and partitions only with the NAME column, else a flat list
            const QStringList columns = arguments.value(arguments.indexOf("--output") + 1).split(',');
            return { 0, columns.contains("NAME") ? blocks : flatBlocks() };
        }

        commands << (QStringList(program) + arguments).join(' ');
        if (program == "chpasswd") {
            input = data;
        }
        const CommandResult result = results.value(program, CommandResult { 0, QByteArray() });
        if (result.exitCode == 0 && program == "useradd") {
            accounts << arguments.last();
        }
        if (result.exitCode == 0 && program == "userdel") {
            accounts.removeAll(arguments.last());
        }
        if (result.exitCode == 0 && program == "systemctl" && arguments.value(0) == "daemon-reload") {
            QFile dropIn(sessionDropIn);
            const QString content = dropIn.open(QIODevice::ReadOnly) ? QString::fromUtf8(dropIn.readAll()) : QString();
            const QRegularExpression userPattern("^User=(\\S+)$", QRegularExpression::MultilineOption);
            const QRegularExpressionMatch user = userPattern.match(content);
            sessionUser = user.hasMatch() ? user.captured(1).toUtf8() : QByteArray("nemo");
        }
        return result;
    }
};

#endif // FAKERUNNER_H
