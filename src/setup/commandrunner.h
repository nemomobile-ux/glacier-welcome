/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef COMMANDRUNNER_H
#define COMMANDRUNNER_H

#include <QByteArray>
#include <QString>
#include <QStringList>

struct CommandResult {
    int exitCode = -1;
    QByteArray output;
};

// The unit tests replace this class, so that they never run a real command.
class CommandRunner {
public:
    virtual ~CommandRunner() = default;
    virtual CommandResult run(const QString& program, const QStringList& arguments, const QByteArray& input = QByteArray()) = 0;
};

// Starts the program directly, without a shell.
class ProcessRunner : public CommandRunner {
public:
    CommandResult run(const QString& program, const QStringList& arguments, const QByteArray& input = QByteArray()) override;
};

#endif // COMMANDRUNNER_H
