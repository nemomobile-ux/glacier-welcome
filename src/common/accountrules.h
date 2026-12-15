/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef ACCOUNTRULES_H
#define ACCOUNTRULES_H

#include <QString>

// Shared by the wizard, which shows the problem while typing, and the root helper, which does not trust the wizard.
namespace AccountRules {

bool isValidName(const QString& name);
bool isValidPassword(const QString& password);

}

#endif // ACCOUNTRULES_H
