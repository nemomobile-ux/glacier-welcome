// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest

import "../src/qml/pages"

// The language of the wizard and of the system that the user chooses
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

        function choose(name) {
            const item = findItem(page, function(it) { return it.label === name && it.visible })
            verify(item, name)
            mouseClick(item)
        }

        function test_systemLanguage() {
            choose("Deutsch")
            choose("English")
            compare(welcome.languages, ["de", "en"])
            compare(setupController.languages, ["de_DE", "en_US"])
            compare(root.pagesShown, 2)
        }
    }
}
