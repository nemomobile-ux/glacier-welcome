/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import QtQuick.Controls

import Nemo
import Nemo.Controls

Page {
    id: accountPage

    readonly property bool nameValid: setupController.isValidName(nameField.text)
    readonly property bool passwordValid: setupController.isValidPassword(passwordField.text)
    readonly property bool passwordsMatch: passwordField.text === repeatField.text
    property string errorText: ""

    headerTools: HeaderToolsLayout {
        title: qsTr("Account")
    }

    function hint() {
        if (accountPage.errorText !== "") {
            return accountPage.errorText
        }
        if (nameField.text !== "" && !accountPage.nameValid) {
            return qsTr("Start the user name with a letter. Use only a-z, 0-9, - and _.")
        }
        if (passwordField.text !== "" && !accountPage.passwordValid) {
            return qsTr("Use at least 8 characters for the password.")
        }
        if (repeatField.text !== "" && !accountPage.passwordsMatch) {
            return qsTr("The passwords don't match.")
        }
        return ""
    }

    function describeError(error) {
        switch (error) {
        case "name-taken":
            return qsTr("This user name is already used. Choose another one.")
        case "invalid-name":
        case "invalid-password":
            return qsTr("The user name or the password can't be used.")
        case "password-failed":
            return qsTr("The system does not accept this password. Choose another one.")
        default:
            return qsTr("The account can't be created. The default account still works. (%1)").arg(error)
        }
    }

    Flickable {
        id: flickable
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            bottom: buttons.top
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
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                text: qsTr("Create your own account. It replaces the default account \"nemo\", which is deleted "
                           + "with all its files at the end of the setup.")
            }

            TextField {
                id: nameField
                width: parent.width
                placeholderText: qsTr("User name")
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText | Qt.ImhLowercaseOnly
                enabled: !setupController.busy
                onTextChanged: accountPage.errorText = ""
            }

            TextField {
                id: passwordField
                width: parent.width
                placeholderText: qsTr("Password")
                echoMode: TextInput.Password
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText | Qt.ImhSensitiveData
                enabled: !setupController.busy
                onTextChanged: accountPage.errorText = ""
            }

            TextField {
                id: repeatField
                width: parent.width
                placeholderText: qsTr("Repeat the password")
                echoMode: TextInput.Password
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText | Qt.ImhSensitiveData
                enabled: !setupController.busy
            }

            Label {
                width: parent.width
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.accentColor
                text: accountPage.hint()
                visible: text !== ""
            }

            Spinner {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: setupController.busy
                enabled: visible
            }
        }
    }

    Column {
        id: buttons
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: Theme.itemSpacingLarge
        }
        spacing: Theme.itemSpacingSmall

        Button {
            width: parent.width
            text: qsTr("Create account")
            primary: true
            enabled: !setupController.busy && accountPage.nameValid && accountPage.passwordValid
                     && accountPage.passwordsMatch
            onClicked: setupController.createAccount(nameField.text, passwordField.text)
        }

        Button {
            width: parent.width
            text: qsTr("Skip")
            enabled: !setupController.busy
            onClicked: root.pageStack.replace(Qt.resolvedUrl("SetupIsEndPage.qml"))
        }
    }

    Connections {
        target: setupController

        function onAccountCreated(error) {
            if (error === "") {
                root.pageStack.replace(Qt.resolvedUrl("SetupIsEndPage.qml"))
            } else {
                accountPage.errorText = accountPage.describeError(error)
            }
        }
    }
}
