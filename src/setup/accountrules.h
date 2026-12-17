/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef ACCOUNTRULES_H
#define ACCOUNTRULES_H

#include <QString>

// The pages use these rules to show the problem while the user types; DeviceSetup checks them again.
namespace AccountRules {

bool isValidName(const QString& name);
bool isValidPassword(const QString& password);

}

#endif // ACCOUNTRULES_H
