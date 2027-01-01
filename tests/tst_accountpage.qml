/*
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import QtQuick.Controls as QQC
import QtTest

import Nemo.Controls

import "../src/qml/components"

// The account page in the window of the wizard: Nemo's window takes the focus from a text field after a tap outside it
Item {
    width: 720
    height: 1440

ApplicationWindow {
    id: root
    width: 720
    height: 1440
    visible: true

    QtObject {
        id: setupController
        property bool busy: false
        property string createdName: ""
        property string createdPassword: ""
        signal accountCreated(string error)
        signal setupFinished(string error)

        function isValidName(name) {
            return /^[a-z][a-z0-9_-]*$/.test(name)
        }
        function isValidPassword(password) {
            return password.length >= 8
        }
        function createAccount(name, password) {
            createdName = name
            createdPassword = password
            accountCreated("")
        }
    }

    initialPage: Page {}

    pageStack.anchors.bottomMargin: inputPanel.height

    InputPanel {
        id: inputPanel
        z: 1
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        focusItem: root.activeFocusItem
    }
}

    TestCase {
        name: "AccountPage"
        when: windowShown

        property Item page: null

        function initTestCase() {
            root.requestActivate()
            tryVerify(function() { return root.active })
        }

        function init() {
            page = root.pageStack.replace(Qt.resolvedUrl("../src/qml/pages/AccountPage.qml"), {}, QQC.StackView.Immediate)
            verify(page)
            waitForRendering(page)
        }

        function field(name) {
            const item = findChild(page, name)
            verify(item, name)
            return item
        }

        // A finger is slower than the keyboard's hide timer, so wait between the keys
        function tapKey(name) {
            waitForRendering(inputPanel, 200)
            const key = findChild(inputPanel, "key-" + name)
            verify(key, "key " + name)
            mouseClick(key)
            wait(500)
            verify(inputPanel.visible, "keyboard open after key " + name)
        }

        function typeText(text) {
            for (const character of text) {
                const lower = character.toLowerCase()
                if (lower !== character) {
                    tapKey("shift")
                }
                tapKey(lower)
            }
        }

        function test_createAccount() {
            const name = field("nameField")
            mouseClick(name)
            verify(inputPanel.visible)
            typeText("jan")
            compare(name.text, "jan")

            const password = field("passwordField")
            mouseClick(password, password.width / 4, password.height / 2)
            typeText("Secret1x")
            // A typo: the last character goes away with backspace
            tapKey("backspace")
            typeText("23")
            compare(password.text, "Secret123")
            verify(password.activeFocus)

            const repeat = field("repeatField")
            mouseClick(repeat, repeat.width / 4, repeat.height / 2)
            typeText("Secret123")
            compare(repeat.text, "Secret123")

            const create = field("createButton")
            verify(create.enabled)
            mouseClick(create)
            compare(setupController.createdName, "jan")
            compare(setupController.createdPassword, "Secret123")
            tryVerify(function() { return root.pageStack.currentItem.objectName === "setupIsEndPage" })
        }

        // The backspace key had a character that the fonts of the images don't have
        function test_backspaceHasIcon() {
            mouseClick(field("nameField"))
            const icon = findChild(inputPanel, "icon-backspace")
            verify(icon, "backspace icon")
            verify(icon.visible)
        }
    }
}
