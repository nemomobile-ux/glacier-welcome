// SPDX-License-Identifier: BSD-3-Clause
import QtQml.Models

// Part of /usr/share/supported-languages as the real model gives it: sorted by name, /etc/locale.conf is en_US.utf8
ListModel {
    property int currentIndex: 2

    ListElement { name: "Česky"; locale: "cs_CZ.utf8" }
    ListElement { name: "Deutsch"; locale: "de_DE.utf8" }
    ListElement { name: "English (US)"; locale: "en_US.utf8" }
    ListElement { name: "Suomi"; locale: "fi_FI.utf8" }
}
