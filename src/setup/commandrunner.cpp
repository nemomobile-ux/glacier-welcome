/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "commandrunner.h"

#include <QDebug>
#include <QProcess>
#include <QProcessEnvironment>

CommandResult ProcessRunner::run(const QString& program, const QStringList& arguments, const QByteArray& input)
{
    QProcessEnvironment environment = QProcessEnvironment::systemEnvironment();
    environment.insert(QStringLiteral("LC_ALL"), QStringLiteral("C.UTF-8"));

    QProcess process;
    process.setProcessEnvironment(environment);
    process.start(program, arguments);

    CommandResult result;
    if (!process.waitForStarted()) {
        qWarning() << "Cannot start" << program << process.errorString();
        return result;
    }
    process.write(input);
    process.closeWriteChannel();

    // No time limit: stopping a file system resize in the middle is worse than waiting.
    process.waitForFinished(-1);

    result.output = process.readAllStandardOutput();
    if (process.exitStatus() == QProcess::NormalExit) {
        result.exitCode = process.exitCode();
    }
    if (result.exitCode != 0) {
        qWarning() << program << "ended with" << result.exitCode << process.readAllStandardError().trimmed();
    }
    return result;
}
