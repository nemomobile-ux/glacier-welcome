// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest

import "../src/qml/pages"

// The language of the wizard and of the system that the user chooses; mock/ has the LanguageModel
Item {
    id: root
    width: 720
    height: 1440

    property int pagesShown: 0

    // The parts of the window that the page uses
    property QtObject pageStack: QtObject {
        function push(url) {
            root.pagesShown++
        }
        function replace(url) {
            root.pagesShown++
        }
    }

    QtObject {
        id: welcome
        property var languages: []
        function setLanguage(locale) {
            languages = languages.concat([locale])
        }
    }

    QtObject {
        id: setupController
        property var languages: []
        function setLanguage(locale) {
            languages = languages.concat([locale])
        }
    }

    LanguagePage {
        id: page
        anchors.fill: parent
    }

    TestCase {
        name: "LanguagePage"
        when: windowShown

        function findItem(parent, check) {
            if (check(parent)) {
                return parent
            }
            for (let i = 0; i < parent.children.length; i++) {
                const found = findItem(parent.children[i], check)
                if (found) {
                    return found
                }
            }
            return null
        }

        function item(name) {
            const found = findItem(page, function(it) { return it.label === name && it.visible })
            verify(found, name)
            return found
        }

        // The languages of Settings, the system language chosen
        function test_settingsLanguages() {
            verify(item("Česky"))
            verify(item("Suomi"))
            verify(item("English (US)").selected)
            verify(!item("Deutsch").selected)
        }

        // A language without a wizard translation is still the system language
        function test_systemLanguage() {
            mouseClick(item("Česky"))
            mouseClick(item("Deutsch"))
            compare(welcome.languages, ["cs_CZ", "de_DE"])
            compare(setupController.languages, ["cs_CZ", "de_DE"])
            compare(root.pagesShown, 2)
            verify(item("Deutsch").selected)
            verify(!item("English (US)").selected)
        }
    }
}
