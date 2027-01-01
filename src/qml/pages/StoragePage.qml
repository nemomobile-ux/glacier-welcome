/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import QtQuick.Controls

import Nemo
import Nemo.Controls

Page {
    id: storagePage

    property bool failed: false

    headerTools: HeaderToolsLayout {
        title: qsTr("Storage")
        showBackButton: !setupController.busy
    }

    function gigabytes(bytes) {
        return (bytes / 1000000000).toFixed(1)
    }

    Column {
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: Theme.itemSpacingLarge
        }
        spacing: Theme.itemSpacingLarge

        Label {
            width: parent.width
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeMedium
            text: qsTr("The system uses %1 GB, and %2 GB of the storage is not used.")
                      .arg(storagePage.gigabytes(setupController.rootSize)).arg(storagePage.gigabytes(setupController.freeSize))
            visible: !storagePage.failed
        }

        Label {
            width: parent.width
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeSmall
            text: qsTr("You can expand the system to the whole storage. Your files stay. "
                       + "Connect the charger, and don't turn off the device before it finishes.")
            visible: !storagePage.failed
        }

        Label {
            width: parent.width
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeMedium
            text: qsTr("The storage can't be expanded. The device works as before, and you can continue.")
            visible: storagePage.failed
        }

        Spinner {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: setupController.busy
            enabled: visible
        }
    }

    Column {
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: Theme.itemSpacingLarge
        }
        spacing: Theme.itemSpacingSmall

        Button {
            width: parent.width
            text: storagePage.failed ? qsTr("Try again") : qsTr("Expand")
            primary: true
            enabled: !setupController.busy
            visible: setupController.canExpand
            onClicked: {
                storagePage.failed = false
                setupController.expandStorage()
            }
        }

        Button {
            width: parent.width
            text: storagePage.failed ? qsTr("Next") : qsTr("Skip")
            enabled: !setupController.busy
            onClicked: root.showAccountPage()
        }
    }

    Connections {
        target: setupController

        function onStorageExpanded(error) {
            if (error === "") {
                root.showAccountPage(true)
            } else {
                storagePage.failed = true
            }
        }
    }
}
