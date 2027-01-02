// SPDX-License-Identifier: BSD-3-Clause
#include "welcome.h"

#include <QCoreApplication>
#include <QTest>

// The wizard's own translation for the system language chosen on the language page
class tst_Welcome : public QObject {
    Q_OBJECT

    QString language() const
    {
        return QCoreApplication::translate("LanguagePage", "Language");
    }

private slots:
    void initTestCase()
    {
        // Finds the .qm files of the build, one directory above the test
        QCoreApplication::setApplicationName(QStringLiteral("glacier-welcome"));
    }

    void translation()
    {
        Welcome welcome;
        welcome.setLanguage(QStringLiteral("de_DE"));
        QCOMPARE(language(), QStringLiteral("Sprache"));
        // No wizard translation: English, not the language chosen before
        welcome.setLanguage(QStringLiteral("cs_CZ"));
        QCOMPARE(language(), QStringLiteral("Language"));
        // The language part when there is no translation for the region
        welcome.setLanguage(QStringLiteral("es_GT"));
        QCOMPARE(language(), QStringLiteral("Idioma"));
    }
};

QTEST_GUILESS_MAIN(tst_Welcome)

#include "tst_welcome.moc"
