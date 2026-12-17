/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick

import Nemo
import Nemo.Controls

// Password with an icon that shows it, like the Wi-Fi password in Settings
TextField {
    id: passwordField

    property alias passwordShown: showIcon.shown

    placeholderText: qsTr("Password")
    echoMode: showIcon.shown ? TextInput.Normal : TextInput.Password
    inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText | Qt.ImhSensitiveData
    rightPadding: showIcon.width

    NemoIcon {
        id: showIcon
        property bool shown: false

        anchors.right: parent.right
        width: parent.height
        height: parent.height
        fillMode: Image.PreserveAspectFit
        source: shown ? "image://theme/eye" : "image://theme/eye-slash"

        MouseArea {
            anchors.fill: parent
            onClicked: showIcon.shown = !showIcon.shown
        }
    }
}
