// SPDX-License-Identifier: BSD-3-Clause
import QtQml

// Records the chosen languages
QtObject {
    objectName: "welcome"
    property var languages: []

    function startWelcome() {
    }

    function endWelcome() {
    }

    function setLanguage(localeName) {
        languages = languages.concat([localeName])
    }
}
