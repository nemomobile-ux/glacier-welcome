/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "accountrules.h"

#include <QRegularExpression>

namespace {
const int MinimumPasswordLength = 8;
const int MaximumPasswordLength = 128;
}

bool AccountRules::isValidName(const QString& name)
{
    // \z and not $, because $ also matches before a final newline
    static const QRegularExpression pattern(QStringLiteral("\\A[a-z][a-z0-9_-]{0,30}\\z"));
    return pattern.match(name).hasMatch();
}

bool AccountRules::isValidPassword(const QString& password)
{
    if (password.length() < MinimumPasswordLength || password.length() > MaximumPasswordLength) {
        return false;
    }

    // chpasswd reads one "name:password" per line
    for (const QChar& character : password) {
        if (character.category() == QChar::Other_Control) {
            return false;
        }
    }
    return true;
}
