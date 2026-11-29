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

Item {
    id: deviceLockUi

    width: codePad.width
    height: visible ? messagesRow.height + lockCode.height + Theme.itemWidthSmall * 4 + Theme.itemSpacingSmall * 6 : 0

    property string firstCode: ""

    SecurityCodeSettings {
        id: securityCodeSettings

        onChanged: {
            fallbackTimer.stop()
            root.pageStack.replace(Qt.resolvedUrl("../pages/SetupIsEndPage.qml"))
        }

        onChangeAborted: {
            fallbackTimer.stop()
            deviceLockUi.firstCode = ""
            lockCodeField.text = ""
            feedbackLabel.text = qsTr("Can't set password")
        }
    }

    Authenticator {
        id: authenticator
    }

    AuthenticationInput {
        id: authInput
        active: true
        registered: true

        onAuthenticationStarted: {
            feedbackLabel.text = qsTr("Enter security code")
            lockCodeField.text = ""
        }

        onFeedback: function(feedback, data) {
            displayFeedback(feedback, data)
        }

        onError: function(error) {
            feedbackLabel.text = qsTr("Error")
            lockCodeField.text = ""
        }

        onAuthenticationEnded: function(confirmed) {
            if (confirmed && !securityCodeSettings.set) {
                feedbackLabel.text = qsTr("Enter new security code")
                lockCodeField.text = ""
            }
        }
    }

    Component.onCompleted: {
        if (!securityCodeSettings.set) {
            feedbackLabel.text = qsTr("Enter security code")
        }
    }

    Column {
        id: codePadColumn
        anchors.bottom: deviceLockUi.bottom

        SequentialAnimation {
            id: animation
            SequentialAnimation {
                loops: 4
                NumberAnimation { target: codePad; property: "anchors.horizontalCenterOffset"; to: 55; duration: 50 }
                NumberAnimation { target: codePad; property: "anchors.horizontalCenterOffset"; to: 0; duration: 50 }
            }
            NumberAnimation { target: codePad; property: "anchors.horizontalCenterOffset"; to: 0; duration: 100 }
        }

        Row {
            id: messagesRow
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            Label {
                id: feedbackLabel
                width: parent.width
                font.pixelSize: Theme.fontSizeMedium
                text: qsTr("Enter security code")
                horizontalAlignment: Text.AlignHCenter
            }
        }

        Item {
            id: lockCode
            width: codePad.width
            height: Theme.itemHeightExtraLarge
            anchors.horizontalCenter: parent.horizontalCenter

            TextField {
                id: lockCodeField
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

    Timer {
        id: fallbackTimer
        interval: 3000
        repeat: false
        onTriggered: {
            if (!securityCodeSettings.set) {
                root.pageStack.replace(Qt.resolvedUrl("../pages/SetupIsEndPage.qml"))
            }
        }
    }

    function submitCode() {
        if (lockCodeField.text.length === 0) {
            return
        }

        if (deviceLockUi.firstCode === "") {
            deviceLockUi.firstCode = lockCodeField.text
            lockCodeField.text = ""
            feedbackLabel.text = qsTr("Repeat security code")
            return
        }

        if (deviceLockUi.firstCode !== lockCodeField.text) {
            deviceLockUi.firstCode = ""
            lockCodeField.text = ""
            feedbackLabel.text = qsTr("Security codes don't match")
            animation.start()
            return
        }

        securityCodeSettings.change(lockCodeField.text)
        fallbackTimer.start()
    }

    function displayFeedback(feedback, data) {
        switch (feedback) {
        case AuthenticationInput.EnterSecurityCode:
            feedbackLabel.text = qsTr("Enter security code")
            lockCodeField.text = ""
            break
        case AuthenticationInput.EnterNewSecurityCode:
        case AuthenticationInput.RepeatNewSecurityCode:
            feedbackLabel.text = qsTr("Enter new security code")
            lockCodeField.text = ""
            break
        case AuthenticationInput.SecurityCodesDoNotMatch:
            feedbackLabel.text = qsTr("Security codes don't match")
            lockCodeField.text = ""
            animation.start()
            break
        case AuthenticationInput.IncorrectSecurityCode:
            feedbackLabel.text = qsTr("Incorrect code")
            lockCodeField.text = ""
            animation.start()
            break
        case AuthenticationInput.TemporarilyLocked:
            feedbackLabel.text = qsTr("Temporarily locked")
            lockCodeField.text = ""
            break
        default:
            break
        }
    }
}
