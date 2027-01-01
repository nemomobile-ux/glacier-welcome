/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "setupcontroller.h"
#include "accountrules.h"

#include <QDebug>

SetupController::SetupController(QObject* parent)
    : QObject(parent)
    , m_setup(&m_runner)
{
    m_worker.moveToThread(&m_thread);
    m_thread.start();
    run([]() { return QString(); }, nullptr);
}

SetupController::~SetupController()
{
    m_thread.quit();
    m_thread.wait();
}

void SetupController::expandStorage()
{
    run([this]() { return m_setup.expandStorage(); }, &SetupController::storageExpanded);
}

void SetupController::createAccount(const QString& name, const QString& password)
{
    run([this, name, password]() { return m_setup.createAccount(name, password); }, &SetupController::accountCreated);
}

void SetupController::setLanguage(const QString& locale)
{
    run([this, locale]() { return m_setup.setLanguage(locale); }, &SetupController::languageChanged);
}

void SetupController::setTimeZone(const QString& zone)
{
    run([this, zone]() { return m_setup.setTimeZone(zone); }, &SetupController::timeChanged);
}

void SetupController::setDate(const QDate& date)
{
    run([this, date]() { return m_setup.setDateTime(QDateTime(date, QTime::currentTime())); },
        &SetupController::timeChanged);
}

void SetupController::setTime(int hour, int minute)
{
    run([this, hour, minute]() { return m_setup.setDateTime(QDateTime(QDate::currentDate(), QTime(hour, minute))); },
        &SetupController::timeChanged);
}

void SetupController::finishSetup()
{
    run([this]() { return m_setup.finishSetup(); }, &SetupController::setupFinished);
}

bool SetupController::isValidName(const QString& name) const
{
    return AccountRules::isValidName(name);
}

bool SetupController::isValidPassword(const QString& password) const
{
    return AccountRules::isValidPassword(password);
}

void SetupController::run(const Operation& operation, Finished finished)
{
    addPending(1);
    QMetaObject::invokeMethod(&m_worker, [this, operation, finished]() {
        const QString error = operation();
        if (!error.isEmpty()) {
            qWarning() << "The setup step failed:" << error;
        }
        const StorageInfo storage = m_setup.storageInfo();
        const bool accountNeeded = m_setup.accountNeeded();
        const QString timeZone = m_setup.timeZone();

        QMetaObject::invokeMethod(this, [this, error, finished, storage, accountNeeded, timeZone]() {
            m_storage = storage;
            m_accountNeeded = accountNeeded;
            m_timeZone = timeZone;
            addPending(-1);
            emit statusChanged();
            if (finished != nullptr) {
                emit(this->*finished)(error);
            }
        });
    });
}

void SetupController::addPending(int count)
{
    const bool wasBusy = busy();
    m_pending += count;
    if (busy() != wasBusy) {
        emit busyChanged();
    }
}
