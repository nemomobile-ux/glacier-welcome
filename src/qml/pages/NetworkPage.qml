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

import Connman 0.2
import QOfono

import org.nemomobile.devicelock 1.0
import org.nemomobile.systemsettings 1.0

Page {
    id: networkPage

    property var selectedService: null
    property bool passwordRequested: false

    headerTools: HeaderToolsLayout {
        id: tools
        title: qsTr("Network")
        drawerLevels: []
        tools: [
            ToolButton {
                iconSource: "image://theme/chevron-right"
                onClicked: networkPage.nextPage()
            }
        ]
    }

    SecurityCodeSettings {
        id: securityCodeSettings
    }

    DateTimeSettings {
        id: dateTimeSettings
    }

    OfonoManager {
        id: ofonoManager
    }

    OfonoSimManager {
        id: simManager
        modemPath: ofonoManager.defaultModem
    }

    TechnologyModel {
        id: wifiModel
        name: "wifi"
    }

    TechnologyModel {
        id: cellularModel
        name: "cellular"
    }

    UserAgent {
        id: userAgent
        onUserInputRequested: function(data) {
            if (networkPage.selectedService) {
                userAgent.sendUserReply({"Passphrase": passphraseField.text})
            }
        }
        onErrorReported: function(error) {
            connectionStatus.text = error
            spinner.visible = false
        }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: contentColumn.height + Theme.itemSpacingLarge * 2
        clip: true

        Column {
            id: contentColumn
            width: parent.width - Theme.itemSpacingLarge * 2
            x: Theme.itemSpacingLarge
            y: Theme.itemSpacingLarge
            spacing: Theme.itemSpacingLarge

            Label {
                width: parent.width
                wrapMode: Text.Wrap
                text: qsTr("Connect to mobile network or Wi-Fi")
                font.pixelSize: Theme.fontSizeMedium
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.fillDarkColor
                visible: simManager.present
            }

            Label {
                visible: simManager.present
                text: qsTr("Mobile network")
                font.pixelSize: Theme.fontSizeLarge
                color: Theme.textColor
            }

            ListViewItemWithActions {
                visible: simManager.present
                label: qsTr("Mobile data")
                description: cellularModel.powered ? qsTr("Enabled") : qsTr("Disabled")
                showNext: false
                iconVisible: false
                onClicked: {
                    cellularModel.powered = !cellularModel.powered
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.fillDarkColor
            }

            ListViewItemWithActions {
                label: qsTr("Wi-Fi")
                description: wifiModel.powered ? qsTr("Enabled") : qsTr("Disabled")
                showNext: false
                iconVisible: false
                onClicked: {
                    wifiModel.powered = !wifiModel.powered
                }
            }

            Label {
                visible: wifiModel.powered
                text: qsTr("Available networks")
                font.pixelSize: Theme.fontSizeLarge
                color: Theme.textColor
            }

            Repeater {
                model: wifiModel
                delegate: ListViewItemWithActions {
                    visible: wifiModel.powered && modelData && modelData.name
                    label: modelData ? modelData.name : ""
                    description: modelData ? (modelData.state === "online" || modelData.state === "ready" ? qsTr("Connected") : "") : ""
                    showNext: false
                    iconVisible: false
                    onClicked: {
                        if (!modelData) {
                            return
                        }
                        networkPage.selectedService = modelData
                        passphraseField.text = modelData.passphrase ? modelData.passphrase : ""
                        connectionStatus.text = ""
                        if (modelData.securityType === NetworkService.SecurityNone) {
                            networkPage.passwordRequested = false
                            spinner.visible = true
                            modelData.requestConnect()
                        } else {
                            networkPage.passwordRequested = true
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.fillDarkColor
                visible: networkPage.passwordRequested
            }

            Label {
                visible: networkPage.passwordRequested
                width: parent.width
                text: networkPage.selectedService ? networkPage.selectedService.name : ""
                font.pixelSize: Theme.fontSizeLarge
                color: Theme.textColor
            }

            TextField {
                id: passphraseField
                visible: networkPage.passwordRequested
                width: parent.width
                echoMode: TextInput.Password
                placeholderText: qsTr("Password")
            }

            Row {
                visible: networkPage.passwordRequested
                width: parent.width
                spacing: Theme.itemSpacingSmall

                Button {
                    width: (parent.width - Theme.itemSpacingSmall) / 2
                    text: qsTr("Cancel")
                    onClicked: {
                        networkPage.passwordRequested = false
                        passphraseField.text = ""
                    }
                }

                Button {
                    width: (parent.width - Theme.itemSpacingSmall) / 2
                    text: qsTr("Connect")
                    primary: true
                    onClicked: {
                        if (networkPage.selectedService) {
                            networkPage.selectedService.passphrase = passphraseField.text
                            spinner.visible = true
                            connectionStatus.text = ""
                            networkPage.selectedService.requestConnect()
                        }
                    }
                }
            }

            Spinner {
                id: spinner
                anchors.horizontalCenter: parent.horizontalCenter
                visible: false
                enabled: visible
            }

            Label {
                id: connectionStatus
                width: parent.width
                wrapMode: Text.Wrap
                color: Theme.textColor
                font.pixelSize: Theme.fontSizeSmall
            }

            Button {
                width: parent.width
                text: qsTr("Skip")
                onClicked: networkPage.nextPage()
            }
        }
    }

    Connections {
        target: networkPage.selectedService
        function onConnectedChanged() {
            if (networkPage.selectedService && (networkPage.selectedService.state === "online" || networkPage.selectedService.state === "ready")) {
                spinner.visible = false
                networkPage.passwordRequested = false
                connectionStatus.text = qsTr("Connected")
            }
        }
        function onConnectRequestFailed(error) {
            spinner.visible = false
            connectionStatus.text = error
        }
    }

    function nextPage() {
        var timeIsValid = new Date().getFullYear() >= 2024
        var timezoneIsSet = dateTimeSettings.timezone !== ""
        if (timeIsValid && timezoneIsSet) {
            if (securityCodeSettings.set) {
                root.pageStack.replace(Qt.resolvedUrl("SetupIsEndPage.qml"))
            } else {
                root.pageStack.replace(Qt.resolvedUrl("SetPasswordPage.qml"))
            }
        } else {
            root.pageStack.replace(Qt.resolvedUrl("SetupTimezonePage.qml"))
        }
    }
}
