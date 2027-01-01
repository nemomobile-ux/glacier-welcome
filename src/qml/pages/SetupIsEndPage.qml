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
    objectName: "setupIsEndPage"

    property bool failed: false
    // finishSetup() succeeded and asked for the restart
    property bool restarting: false

    headerTools: HeaderToolsLayout {
        id: tools
        title: qsTr("Setup Complete")
        showBackButton: !setupController.busy && !setupIsEndPage.restarting
    }

    Label{
        id: endLabel
        anchors.centerIn: parent
        width: parent.width - Theme.itemSpacingLarge * 2
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        font.pixelSize: Theme.fontSizeLarge
        text: qsTr("Your device is ready to work")
    }

    Label {
        id: restartLabel
        width: endLabel.width
        height: visible ? implicitHeight : 0
        anchors {
            top: endLabel.bottom
            topMargin: Theme.itemSpacingMedium
            horizontalCenter: parent.horizontalCenter
        }
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        visible: !setupIsEndPage.failed
        text: setupIsEndPage.restarting ? qsTr("The device restarts now.")
                                        : qsTr("The device restarts to apply the settings.")
    }

    Button{
        id: endButton
        objectName: "endButton"
        text: setupIsEndPage.failed ? qsTr("Ok") : qsTr("Restart")
        enabled: !setupController.busy && !setupIsEndPage.restarting
        onClicked: {
            if (setupIsEndPage.failed) {
                Qt.quit()
            } else {
                setupController.finishSetup()
            }
        }
        anchors{
            top: restartLabel.bottom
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
        target: setupController

        function onSetupFinished(error) {
            if (error === "") {
                // systemd stops the wizard while the device restarts
                setupIsEndPage.restarting = true
                restartTimer.start()
                return
            }
            setupIsEndPage.failed = true
            if (error === "restart-failed") {
                errorLabel.text = qsTr("The device can't restart. Restart it to apply the settings.")
                return
            }
            errorLabel.text = qsTr("The setup can't be finished. The device works, and the setup starts again "
                                   + "the next time you turn it on. (%1)").arg(error)
        }
    }

    Timer {
        id: restartTimer
        interval: 60000
        onTriggered: {
            setupIsEndPage.restarting = false
            setupIsEndPage.failed = true
            errorLabel.text = qsTr("The device can't restart. Restart it to apply the settings.")
        }
    }
}
