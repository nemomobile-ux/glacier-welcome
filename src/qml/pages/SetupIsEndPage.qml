/****************************************************************************************
**
** Copyright (C) 2025 Sergey Chupligin <mail@neochapay.ru>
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

import "../components"

Page {
    id: setupIsEndPage

    headerTools: HeaderToolsLayout {
        id: tools
        title: qsTr("Setup Complete")
    }

    Label{
        id: endLabel
        anchors.centerIn: parent
        width: parent.width - Theme.itemSpacingLarge * 2
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        font.pixelSize: Theme.fontSizeLarge
        text: setupClient.restartNeeded ? qsTr("Restart the device to log in with your new account.")
                                        : qsTr("Your device is ready to work")
    }

    Button{
        id: endButton
        text: setupClient.restartNeeded ? qsTr("Restart") : qsTr("Ok")
        enabled: !setupClient.busy
        onClicked: setupClient.finishSetup()
        anchors{
            top: endLabel.bottom
            topMargin: Theme.itemSpacingMedium
            horizontalCenter: parent.horizontalCenter
        }
    }

    Label {
        id: errorLabel
        width: endLabel.width
        anchors {
            top: endButton.bottom
            topMargin: Theme.itemSpacingMedium
            horizontalCenter: parent.horizontalCenter
        }
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        font.pixelSize: Theme.fontSizeSmall
    }

    Connections {
        target: setupClient

        function onSetupFinished(error) {
            if (error !== "") {
                // The wizard starts again at the next login.
                console.warn("Cannot finish the setup:", error)
                Qt.quit()
            } else if (setupClient.restartNeeded) {
                setupClient.restart()
            } else {
                Qt.quit()
            }
        }

        function onRestartFailed(error) {
            errorLabel.text = qsTr("The device can't restart. Turn it off and on again.")
        }
    }
}
