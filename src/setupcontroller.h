/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef SETUPCONTROLLER_H
#define SETUPCONTROLLER_H

#include "commandrunner.h"
#include "devicesetup.h"

#include <QDateTime>
#include <QObject>
#include <QThread>

#include <functional>

// Runs the steps of DeviceSetup for the pages, one after another in a thread, because some of them take minutes.
class SetupController : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(bool canExpand READ canExpand NOTIFY statusChanged)
    Q_PROPERTY(double rootSize READ rootSize NOTIFY statusChanged)
    Q_PROPERTY(double freeSize READ freeSize NOTIFY statusChanged)
    Q_PROPERTY(bool accountNeeded READ accountNeeded NOTIFY statusChanged)
    Q_PROPERTY(QString timeZone READ timeZone NOTIFY statusChanged)
public:
    explicit SetupController(QObject* parent = nullptr);
    ~SetupController() override;

    bool busy() const { return m_pending > 0; }
    bool canExpand() const { return m_storage.canExpand; }
    double rootSize() const { return m_storage.rootSize; }
    double freeSize() const { return m_storage.freeSize; }
    bool accountNeeded() const { return m_accountNeeded; }
    QString timeZone() const { return m_timeZone; }

    Q_INVOKABLE void expandStorage();
    Q_INVOKABLE void createAccount(const QString& name, const QString& password);
    Q_INVOKABLE void setLanguage(const QString& locale);
    Q_INVOKABLE void setTimeZone(const QString& zone);
    Q_INVOKABLE void setDate(const QDate& date);
    Q_INVOKABLE void setTime(int hour, int minute);
    Q_INVOKABLE void finishSetup();

    Q_INVOKABLE bool isValidName(const QString& name) const;
    Q_INVOKABLE bool isValidPassword(const QString& password) const;

signals:
    void busyChanged();
    void statusChanged();
    // error is empty when the operation succeeded
    void storageExpanded(const QString& error);
    void accountCreated(const QString& error);
    void languageChanged(const QString& error);
    void timeChanged(const QString& error);
    void setupFinished(const QString& error);

private:
    using Operation = std::function<QString()>;
    using Finished = void (SetupController::*)(const QString& error);

    // Runs the operation in the thread, reads the new status, and emits the signal here
    void run(const Operation& operation, Finished finished);
    void addPending(int count);

    ProcessRunner m_runner;
    DeviceSetup m_setup; // Only the thread uses it
    QThread m_thread;
    QObject m_worker; // Lives in the thread

    int m_pending = 0;
    StorageInfo m_storage;
    bool m_accountNeeded = false;
    QString m_timeZone;
};

#endif // SETUPCONTROLLER_H
