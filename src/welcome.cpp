/****************************************************************************************
**
** Copyright (C) 2025 Sergey Chupligin <mail@neochapay.ru>
** All rights reserved.
**
** You may use this file under the terms of BSD license as follows:
**
** Redistribution and use in source and binary forms, with or without
** modification, are permitted provided that the following conditions are met:
**     * Redistributions of source code must retain the above copyright
**       notice, this list of conditions and the following disclaimer.
**     * Redistributions in binary form must reproduce the above copyright
**       notice, this list of conditions and the following disclaimer in the
**       documentation and/or other materials provided with the distribution.
**     * Neither the name of the author nor the
**       names of its contributors may be used to endorse or promote products
**       derived from this software without specific prior written permission.
**
** THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
** ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
** WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
** DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDERS OR CONTRIBUTORS BE LIABLE FOR
** ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
** (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
** LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
** ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
** (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
** SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
**
****************************************************************************************/

#include "welcome.h"

#include <QCoreApplication>
#include <QDBusVariant>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QLocale>
#include <QQmlEngine>

Welcome::Welcome(QObject* parent)
    : QObject(parent)
    , m_mceDbus(new QDBusInterface("com.nokia.mce", "/com/nokia/mce/request", "com.nokia.mce.request", QDBusConnection::systemBus(), this))
    , m_translator(nullptr)
{
}

void Welcome::startWelcome()
{
    m_mceDbus->asyncCall("set_config", QDBusObjectPath("/system/osso/dsm/display/inhibit_blank_mode").path(), QVariant::fromValue(QDBusVariant(3)));
    m_mceDbus->asyncCall("req_tklock_mode_change", "unlocked");
    m_mceDbus->asyncCall("set_config", QDBusObjectPath("/system/osso/dsm/locks/tklock_blank_disable").path(), QVariant::fromValue(QDBusVariant(1)));
}

void Welcome::endWelcome()
{
    m_mceDbus->asyncCall("set_config", QDBusObjectPath("/system/osso/dsm/display/inhibit_blank_mode").path(), QVariant::fromValue(QDBusVariant(0)));
    m_mceDbus->asyncCall("req_tklock_mode_change", "locked");
    m_mceDbus->asyncCall("set_config", QDBusObjectPath("/system/osso/dsm/locks/tklock_blank_disable").path(), QVariant::fromValue(QDBusVariant(0)));
}

void Welcome::setLanguage(const QString& localeName)
{
    QLocale locale(localeName);
    QLocale::setDefault(locale);

    QTranslator* translator = new QTranslator(this);
    const QString appName = QCoreApplication::applicationName();
    const QString translationsPath = QStringLiteral("/usr/share/%1/translations/").arg(appName);
    const QStringList searchPaths = {
        translationsPath,
        QStringLiteral(":/translations/"),
        QCoreApplication::applicationDirPath() + QStringLiteral("/translations/"),
        QCoreApplication::applicationDirPath() + QStringLiteral("/../translations/"),
        QCoreApplication::applicationDirPath() + QStringLiteral("/../"),
        QCoreApplication::applicationDirPath() + QStringLiteral("/../../"),
        QDir::currentPath() + QStringLiteral("/translations/"),
        QDir::currentPath() + QStringLiteral("/")
    };

    bool loaded = false;
    for (const QString& path : searchPaths) {
        if (translator->load(locale, appName, QStringLiteral("_"), path)) {
            loaded = true;
            break;
        }
    }

    if (!loaded) {
        qWarning() << "Failed to load translation for" << localeName << "in" << searchPaths;
        translator->deleteLater();
        return;
    }

    if (m_translator) {
        QCoreApplication::removeTranslator(m_translator);
        m_translator->deleteLater();
    }

    QCoreApplication::installTranslator(translator);
    m_translator = translator;

    const auto engines = qmlEngine(this);
    if (engines) {
        engines->retranslate();
    }
}

void Welcome::markSetupDone()
{
    QDir dir(QStringLiteral("/etc/glacier"));
    if (!dir.exists()) {
        dir.mkpath(QStringLiteral("."));
    }

    QFile file(QStringLiteral("/etc/glacier/setup.done"));
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text)) {
        qWarning() << "Failed to create /etc/glacier/setup.done";
        return;
    }
    file.write("done\n");
    file.close();
}
