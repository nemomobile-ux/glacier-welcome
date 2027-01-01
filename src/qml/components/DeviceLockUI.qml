/****************************************************************************************
**
** Copyright (C) 2020-2025 Chupligin Sergey <neochapay@gmail.com>
** All rights reserved.
**
** You may use this file under the terms of BSD license as follows:
**
** Redistribution and use in source and binary forms, with or without
** modification, are permitted provided that the following conditions are met:
**     * Redistributions of source code must retain the above copyright
**       notice, this list of conditions and the following disclaimer.
**     * Redistributions in binary form must reproduce the above copyright
**       notice, this list of conditions and the following disclaimer in the
**       documentation and/or other materials provided with the distribution.
**     * Neither the name of the author nor the
**       names of its contributors may be used to endorse or promote products
**       derived from this software without specific prior written permission.
**
** THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
** ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
** WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
** DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDERS OR CONTRIBUTORS BE LIABLE FOR
** ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
** (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
** LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
** ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
** (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
** SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
**
****************************************************************************************/

import QtQuick
import Nemo
import Nemo.Controls

import org.nemomobile.devicelock 1.0

// Sets a new security code. The devicelock daemon asks for it twice and checks its length.
Item {
    id: deviceLockUi

    width: codePad.width
    height: codePadColumn.height

    // Typed before the daemon asked for it
    property string pendingCode: ""
    property bool daemonWaits: false
    readonly property bool codeAcceptable: lockCodeField.text.length >= authInput.minimumCodeLength
                                           && lockCodeField.text.length <= authInput.maximumCodeLength

    SecurityCodeSettings {
        id: securityCodeSettings
        objectName: "securityCodeSettings"

        onChanged: root.showStoragePage(true)

        onChangeAborted: {
            deviceLockUi.daemonWaits = false
            deviceLockUi.pendingCode = ""
            feedbackLabel.text = qsTr("Enter a new security code")
            errorLabel.text = qsTr("The security code can't be set.")
        }
    }

    AuthenticationInput {
        id: authInput
        objectName: "authInput"
        active: true
        registered: true

        onAuthenticationStarted: function(feedback, data) {
            deviceLockUi.daemonWaits = true
            if (feedback === AuthenticationInput.EnterNewSecurityCode && deviceLockUi.pendingCode !== "") {
                authInput.enterSecurityCode(deviceLockUi.pendingCode)
                deviceLockUi.pendingCode = ""
            } else {
                displayFeedback(feedback)
            }
        }

        onFeedback: function(feedback, data) {
            displayFeedback(feedback)
        }

        onAuthenticationUnavailable: function(error) {
            showError()
        }

        onError: function(error) {
            showError()
        }

        onAuthenticationEnded: function(confirmed) {
            deviceLockUi.daemonWaits = false
        }
    }

    Column {
        id: codePadColumn
        width: parent.width
        spacing: Theme.itemSpacingSmall

        SequentialAnimation {
            id: animation
            SequentialAnimation {
                loops: 4
                NumberAnimation { target: codePad; property: "anchors.horizontalCenterOffset"; to: 55; duration: 50 }
                NumberAnimation { target: codePad; property: "anchors.horizontalCenterOffset"; to: 0; duration: 50 }
            }
            NumberAnimation { target: codePad; property: "anchors.horizontalCenterOffset"; to: 0; duration: 100 }
        }

        Label {
            id: feedbackLabel
            width: parent.width
            font.pixelSize: Theme.fontSizeMedium
            text: qsTr("Enter a new security code")
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
        }

        Label {
            id: errorLabel
            objectName: "errorLabel"
            width: parent.width
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.accentColor
            text: qsTr("Use at least %n digits.", "", authInput.minimumCodeLength)
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
        }

        Item {
            id: lockCode
            width: codePad.width
            height: Theme.itemHeightExtraLarge
            anchors.horizontalCenter: parent.horizontalCenter

            TextField {
                id: lockCodeField
                objectName: "lockCodeField"
                width: parent.width - Theme.itemSpacingSmall * 2
                anchors {
                    left: parent.left
                    leftMargin: Theme.itemSpacingSmall
                    verticalCenter: parent.verticalCenter
                }
                horizontalAlignment: TextInput.AlignHCenter
                background: Item {}
                readOnly: true
                echoMode: TextInput.PasswordEchoOnEdit
                font.pixelSize: Theme.fontSizeExtraLarge
                maximumLength: authInput.maximumCodeLength
            }
        }

        Grid {
            id: codePad
            width: Theme.itemWidthSmall * 3 + Theme.itemSpacingSmall * 4
            height: childrenRect.height
            anchors.horizontalCenter: parent.horizontalCenter
            padding: Theme.itemSpacingSmall
            spacing: Theme.itemSpacingSmall
            columns: 3
            Repeater {
                model: ["1","2","3","4","5","6","7","8","9","<","0","OK"]
                delegate: NumPadButton {
                    objectName: "key" + modelData
                    enabled: modelData !== "OK" || deviceLockUi.codeAcceptable
                    opacity: enabled ? 1 : 0.4
                    onDigitClicked: function(digit) {
                        if (digit !== "<" && digit !== "OK") {
                            lockCodeField.insert(lockCodeField.cursorPosition, digit)
                        } else if (digit === "OK") {
                            submitCode()
                        } else if (digit === "<") {
                            lockCodeField.text = lockCodeField.text.slice(0, -1)
                        }
                    }
                    onDigitPressAndHold: function(digit) {
                        if (digit === "<") {
                            lockCodeField.text = ""
                        }
                    }
                }
            }
        }
    }

    // Stops a change of the code that the daemon has started
    function cancel() {
        if (deviceLockUi.daemonWaits || deviceLockUi.pendingCode !== "") {
            securityCodeSettings.cancel()
        }
    }

    // Goes on without a security code
    function skip() {
        securityCodeSettings.cancel()
        root.showStoragePage()
    }

    function submitCode() {
        errorLabel.text = ""
        if (deviceLockUi.daemonWaits) {
            authInput.enterSecurityCode(lockCodeField.text)
        } else {
            deviceLockUi.pendingCode = lockCodeField.text
            securityCodeSettings.change("")
        }
        lockCodeField.text = ""
    }

    function showError() {
        deviceLockUi.daemonWaits = false
        deviceLockUi.pendingCode = ""
        lockCodeField.text = ""
        errorLabel.text = qsTr("The security code can't be set.")
    }

    function displayFeedback(feedback) {
        lockCodeField.text = ""
        switch (feedback) {
        case AuthenticationInput.EnterSecurityCode:
            feedbackLabel.text = qsTr("Enter the current security code")
            break
        case AuthenticationInput.EnterNewSecurityCode:
            feedbackLabel.text = qsTr("Enter a new security code")
            break
        case AuthenticationInput.RepeatNewSecurityCode:
            feedbackLabel.text = qsTr("Repeat the security code")
            break
        case AuthenticationInput.SecurityCodesDoNotMatch:
            errorLabel.text = qsTr("The security codes don't match.")
            animation.start()
            break
        case AuthenticationInput.NewSecurityCodeTooShort:
            errorLabel.text = qsTr("Use at least %n digits.", "", authInput.minimumCodeLength)
            animation.start()
            break
        case AuthenticationInput.NewSecurityCodeTooLong:
            errorLabel.text = qsTr("Use at most %n digits.", "", authInput.maximumCodeLength)
            animation.start()
            break
        case AuthenticationInput.IncorrectSecurityCode:
            errorLabel.text = qsTr("Incorrect code")
            animation.start()
            break
        case AuthenticationInput.TemporarilyLocked:
            errorLabel.text = qsTr("Temporarily locked")
            break
        default:
            break
        }
    }
}
