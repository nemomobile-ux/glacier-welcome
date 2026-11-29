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
import org.glacier.welcome 1.0

Page {
    id: timezonePage

    headerTools: HeaderToolsLayout {
        id: tools
        title: qsTr("Time zone")
    }

    DateTimeSettings {
        id: dateTimeSettings
    }

    TimeZonesModel {
        id: timeZonesModel
    }

    Flickable {
        id: contentFlickable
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

            ListViewItemWithActions {
                width: parent.width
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

            Repeater {
                model: timeZonesModel
                delegate: ListViewItemWithActions {
                    width: contentColumn.width
                    label: model.name
                    selected: dateTimeSettings.timezone === model.name
                    showNext: false
                    iconVisible: false
                    onClicked: {
                        dateTimeSettings.timezone = model.name
                    }
                }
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
        onClicked: {
            root.pageStack.replace(Qt.resolvedUrl("SetupDatePage.qml"))
        }
    }
}
