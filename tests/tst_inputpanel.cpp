/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <QObject>
#include <QQmlEngine>
#include <QtQuickTest>

// The fake devicelock module in mock/ also works when the test runs without ctest (tests/run-valgrind.sh)
class Setup : public QObject {
    Q_OBJECT
public slots:
    void qmlEngineAvailable(QQmlEngine* engine)
    {
        engine->addImportPath(QStringLiteral(QUICK_TEST_SOURCE_DIR "/mock"));
    }
};

QUICK_TEST_MAIN_WITH_SETUP(inputpanel, Setup)

#include "tst_inputpanel.moc"
