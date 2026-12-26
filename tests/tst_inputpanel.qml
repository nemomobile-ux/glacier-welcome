/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import QtTest

import Nemo.Controls

import "../src/qml/components"

Item {
    id: window
    width: 720
    height: 1440

    Flickable {
        id: flickable
        width: parent.width
        height: parent.height - panel.height
        contentHeight: 2000

        TextField {
            id: nameField
            width: parent.width
        }
        TextField {
            id: timeField
            y: 200
            width: parent.width
            inputMask: "99:99;_"
            inputMethodHints: Qt.ImhDigitsOnly
        }
        TextField {
            id: lowField
            y: 1300
            width: parent.width
        }
    }

    InputPanel {
        id: panel
        width: parent.width
        anchors.bottom: parent.bottom
        focusItem: window.Window.activeFocusItem
    }

    TestCase {
        name: "InputPanel"
        when: windowShown

        function init() {
            nameField.text = ""
            timeField.text = "12:34"
            flickable.contentY = 0
            nameField.focus = false
            timeField.focus = false
            lowField.focus = false
            tryCompare(panel, "visible", false)
        }

        // A touch takes the focus from the field in a real window, so do the same here
        function press(name) {
            waitForRendering(panel, 200) // A new row of keys gets its layout with the next frame
            const key = findChild(panel, "key-" + name)
            verify(key, "key " + name)
            panel._field.focus = false
            mouseClick(key)
        }

        function test_types() {
            nameField.forceActiveFocus()
            compare(panel.visible, true)
            press("j")
            press("shift")
            press("a")
            press("n")
            press("symbols")
            press("_")
            press("symbols")
            press("x")
            compare(nameField.text, "jAn_x")
            press("backspace")
            compare(nameField.text, "jAn_")
            nameField.cursorPosition = 1
            press("backspace")
            compare(nameField.text, "An_")
            compare(nameField.activeFocus, true)
        }

        function test_allAscii() {
            nameField.forceActiveFocus()
            for (const key of ["a", "z", "0", "9"]) {
                verify(findChild(panel, "key-" + key), key)
            }
            panel._symbols = true
            for (let code = 33; code < 127; ++code) {
                const character = String.fromCharCode(code)
                if (!/[A-Za-z]/.test(character)) {
                    verify(findChild(panel, "key-" + character), character)
                }
            }
        }

        function test_hides() {
            nameField.forceActiveFocus()
            press("hide")
            tryCompare(panel, "visible", false)
            compare(panel.height, 0)
        }

        function test_touchBetweenKeys() {
            nameField.forceActiveFocus()
            panel._field.focus = false
            mouseClick(panel, 1, 1)
            compare(nameField.activeFocus, true)
            compare(nameField.text, "")
        }

        function test_digits() {
            timeField.forceActiveFocus()
            verify(!findChild(panel, "key-q"))
            timeField.cursorPosition = 0
            press("0")
            press("7")
            press("5")
            press("9")
            compare(timeField.text, "07:59")
        }

        function test_scrollsToField() {
            lowField.forceActiveFocus()
            tryVerify(function() {
                return lowField.y + lowField.height <= flickable.contentY + flickable.height
            })
        }
    }
}
