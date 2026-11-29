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

Page {
    id: datePage

    headerTools: HeaderToolsLayout {
        id: tools
        title: qsTr("Date")
        showBackButton: true
    }

    DateTimeSettings {
        id: dateTimeSettings
    }

    Column {
        anchors.fill: parent
        anchors.margins: Theme.itemSpacingLarge
        spacing: Theme.itemSpacingLarge

        Label {
            width: parent.width
            text: qsTr("Set date")
            font.pixelSize: Theme.fontSizeMedium
        }

        Row {
            width: parent.width
            height: Theme.itemHeightMedium
            spacing: Theme.itemSpacingSmall

            Button {
                width: Theme.itemHeightMedium
                height: Theme.itemHeightMedium
                text: "<"
                onClicked: {
                    var d = new Date(datePicker.selectedDate)
                    datePicker.selectedDate = new Date(d.setMonth(d.getMonth() - 1))
                }
            }

            Label {
                width: parent.width - Theme.itemHeightMedium * 2 - Theme.itemSpacingSmall * 2
                height: Theme.itemHeightMedium
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: Qt.formatDate(datePicker.selectedDate, "MMMM yyyy")
                font.pixelSize: Theme.fontSizeLarge
            }

            Button {
                width: Theme.itemHeightMedium
                height: Theme.itemHeightMedium
                text: ">"
                onClicked: {
                    var d = new Date(datePicker.selectedDate)
                    datePicker.selectedDate = new Date(d.setMonth(d.getMonth() + 1))
                }
            }
        }

        DatePicker {
            id: datePicker
            width: parent.width
            showBackButton: false
            showForwardButton: false
            onDateSelect: function(date) {
                dateTimeSettings.setDate(date)
            }
        }

        Button {
            width: parent.width
            text: qsTr("Next")
            primary: true
            onClicked: {
                root.pageStack.replace(Qt.resolvedUrl("SetupTimePage.qml"))
            }
        }
    }
}
