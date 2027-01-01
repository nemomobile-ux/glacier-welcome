/****************************************************************************************
**
** Copyright (C) 2026 Sergey Chupligin <mail@neochapay.ru>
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
import QtQuick.Controls

import Nemo
import Nemo.Controls

import org.nemomobile.devicelock 1.0

Page {
    id: timePage

    headerTools: HeaderToolsLayout {
        id: tools
        title: qsTr("Time")
        showBackButton: !setupController.busy
    }

    SecurityCodeSettings {
        id: securityCodeSettings
    }

    Flickable {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            bottom: nextButton.top
            margins: Theme.itemSpacingLarge
        }
        contentHeight: contentColumn.height
        clip: true

        Column {
            id: contentColumn
            width: parent.width
            spacing: Theme.itemSpacingLarge

            Label {
                width: parent.width
                text: qsTr("Set time")
                font.pixelSize: Theme.fontSizeMedium
            }

            TextField {
                id: timeField
                // Keeps the seconds of a clock that is right already
                property string shownTime: ""
                Component.onCompleted: shownTime = text
                width: parent.width
                text: Qt.formatDateTime(new Date(), "HH:mm")
                inputMethodHints: Qt.ImhDigitsOnly
                inputMask: "99:99;_"
                validator: RegularExpressionValidator { regularExpression: /([01][0-9]|2[0-3]):[0-5][0-9]/ }
                horizontalAlignment: TextInput.AlignHCenter
                font.pixelSize: Theme.fontSizeExtraLarge
            }
        }
    }

    Button {
        id: nextButton
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: Theme.itemSpacingLarge
        }
        text: qsTr("Next")
        primary: true
        enabled: timeField.acceptableInput && !setupController.busy
        onClicked: {
            var values = timeField.text.split(":")
            if (timeField.text !== timeField.shownTime) {
                setupController.setTime(parseInt(values[0], 10), parseInt(values[1], 10))
            }
            if (securityCodeSettings.set) {
                root.showStoragePage()
            } else {
                root.pageStack.push(Qt.resolvedUrl("SetPasswordPage.qml"))
            }
        }
    }
}
