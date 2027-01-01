/*
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import QtQuick.Controls as QQC
import QtTest

import Nemo.Controls

// The end page: the device restarts after the setup finished, and stays as it is when the setup failed
Item {
    width: 720
    height: 1440

ApplicationWindow {
    id: root
    width: 720
    height: 1440
    visible: true

    QtObject {
        id: setupController
        property bool busy: false
        property int finishCount: 0
        signal setupFinished(string error)

        function finishSetup() {
            finishCount++
        }
    }

    initialPage: Page {}
}

    TestCase {
        name: "SetupIsEndPage"
        when: windowShown

        property Item page: null

        function init() {
            setupController.finishCount = 0
            page = root.pageStack.replace(Qt.resolvedUrl("../src/qml/pages/SetupIsEndPage.qml"), {},
                                          QQC.StackView.Immediate)
            verify(page)
            waitForRendering(page)
        }

        function button() {
            const item = findChild(page, "endButton")
            verify(item)
            return item
        }

        function test_restart() {
            compare(button().text, "Restart")
            mouseClick(button())
            compare(setupController.finishCount, 1)

            setupController.setupFinished("")
            verify(page.restarting)
            verify(!page.failed)
            verify(!button().enabled)
        }

        function test_setupFailed() {
            mouseClick(button())
            setupController.setupFinished("account-in-use")
            verify(!page.restarting)
            verify(page.failed)
            compare(button().text, "Ok")
            verify(button().enabled)
        }

        function test_restartFailed() {
            mouseClick(button())
            setupController.setupFinished("restart-failed")
            verify(!page.restarting)
            verify(page.failed)
            verify(button().enabled)
        }
    }
}
