// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest

import org.nemomobile.devicelock

import "../src/qml/components"

Item {
    id: root
    width: 720
    height: 1200

    property int nextPageShown: 0

    function showStoragePage() {
        nextPageShown++
    }

    Component {
        id: lockComponent
        DeviceLockUI {}
    }

    TestCase {
        name: "DeviceLockUI"
        when: windowShown

        property var ui
        property var settings
        property var input

        function init() {
            root.nextPageShown = 0
            ui = createTemporaryObject(lockComponent, root)
            settings = findChild(ui, "securityCodeSettings")
            input = findChild(ui, "authInput")
            verify(settings)
            verify(input)
        }

        function typeCode(code) {
            for (let i = 0; i < code.length; i++) {
                mouseClick(findChild(ui, "key" + code[i]))
            }
        }

        function test_codeShorterThanMinimum() {
            typeCode("1234")
            verify(!findChild(ui, "keyOK").enabled)
            typeCode("5")
            verify(findChild(ui, "keyOK").enabled)
        }

        // The code goes to the daemon twice; it sets the code and the next page comes
        function test_setCode() {
            typeCode("12345")
            mouseClick(findChild(ui, "keyOK"))
            compare(settings.changeCalls, 1)

            input.authenticationStarted(AuthenticationInput.EnterNewSecurityCode, {})
            compare(input.enteredCodes, ["12345"])

            input.feedback(AuthenticationInput.RepeatNewSecurityCode, {})
            typeCode("12345")
            mouseClick(findChild(ui, "keyOK"))
            compare(input.enteredCodes, ["12345", "12345"])
            compare(settings.changeCalls, 1)

            settings.changed("token")
            compare(root.nextPageShown, 1)
        }

        function test_codesDoNotMatch() {
            typeCode("12345")
            mouseClick(findChild(ui, "keyOK"))
            input.authenticationStarted(AuthenticationInput.EnterNewSecurityCode, {})
            input.feedback(AuthenticationInput.SecurityCodesDoNotMatch, {})
            input.feedback(AuthenticationInput.EnterNewSecurityCode, {})
            compare(findChild(ui, "errorLabel").text, "The security codes don't match.")
            compare(findChild(ui, "lockCodeField").text, "")
            compare(root.nextPageShown, 0)
        }

        function test_skip() {
            ui.skip()
            compare(settings.cancelCalls, 1)
            compare(root.nextPageShown, 1)
        }
    }
}
