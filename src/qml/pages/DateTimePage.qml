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

import org.nemomobile.systemsettings 1.0
import org.nemomobile.devicelock 1.0

import org.glacier.welcome 1.0

Page {
    id: dateTimePage

    headerTools: HeaderToolsLayout {
        id: tools
        title: qsTr("Date and time")
    }

    DateTimeSettings {
        id: dateTimeSettings
    }

    SecurityCodeSettings {
        id: securityCodeSettings
    }

    TimeZonesModel {
        id: timeZonesModel
    }

    property bool timeIsValid: new Date().getFullYear() >= 2024

    Component.onCompleted: {
        if (timeIsValid && dateTimeSettings.timezone !== "") {
            autoSkipTimer.start()
        }
    }

    Timer {
        id: autoSkipTimer
        interval: 1500
        repeat: false
        onTriggered: {
            dateTimePage.nextPage()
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
                text: qsTr("Set date, time and time zone")
                font.pixelSize: Theme.fontSizeMedium
            }

            ListViewItemWithActions {
                label: qsTr("Automatic time update")
                description: dateTimeSettings.automaticTimeUpdate ? qsTr("Enabled") : qsTr("Disabled")
                showNext: false
                iconVisible: false
                onClicked: {
                    dateTimeSettings.automaticTimeUpdate = !dateTimeSettings.automaticTimeUpdate
                }
            }

            ListViewItemWithActions {
                label: qsTr("Automatic time zone update")
                description: dateTimeSettings.automaticTimezoneUpdate ? qsTr("Enabled") : qsTr("Disabled")
                showNext: false
                iconVisible: false
                onClicked: {
                    dateTimeSettings.automaticTimezoneUpdate = !dateTimeSettings.automaticTimezoneUpdate
                }
            }

            Label {
                width: parent.width
                text: qsTr("Current time zone") + ": " + dateTimeSettings.timezone
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
            }

            TextField {
                id: timezoneSearch
                width: parent.width
                placeholderText: qsTr("Search time zone")
                onTextChanged: timeZonesModel.search(text)
            }

            ListView {
                id: tzList
                width: parent.width
                height: Theme.itemHeightLarge * 4
                clip: true
                model: timeZonesModel

                delegate: ListViewItemWithActions {
                    label: model.name
                    selected: dateTimeSettings.timezone === model.name
                    showNext: false
                    iconVisible: false
                    onClicked: {
                        dateTimeSettings.timezone = model.name
                    }
                }
            }

            Label {
                width: parent.width
                text: qsTr("Date") + ": " + Qt.formatDate(new Date(), "dd.MM.yyyy")
                font.pixelSize: Theme.fontSizeSmall
            }

            DatePicker {
                id: datePicker
                width: parent.width
                onDateSelect: function(date) {
                    dateTimeSettings.setDate(date)
                }
            }

            Label {
                width: parent.width
                text: qsTr("Time")
                font.pixelSize: Theme.fontSizeSmall
            }

            TextField {
                id: timeField
                width: parent.width
                text: Qt.formatDateTime(new Date(), "HH:mm")
                inputMethodHints: Qt.ImhDigitsOnly
                inputMask: "00:00;_"
                horizontalAlignment: TextInput.AlignHCenter

                onEditingFinished: {
                    var values = text.split(":")
                    if (values.length === 2) {
                        dateTimeSettings.setTime(parseInt(values[0]), parseInt(values[1]))
                    }
                }
            }

            Button {
                width: parent.width
                text: qsTr("Next")
                primary: true
                onClicked: dateTimePage.nextPage()
            }
        }
    }

    function nextPage() {
        if (securityCodeSettings.set) {
            root.pageStack.replace(Qt.resolvedUrl("SetupIsEndPage.qml"))
        } else {
            root.pageStack.replace(Qt.resolvedUrl("SetPasswordPage.qml"))
        }
    }
}
