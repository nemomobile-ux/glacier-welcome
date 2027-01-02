// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest

// After a successful Wi-Fi connection the wizard goes on by itself
Item {
    id: testRoot
    width: 720
    height: 1440

    // A secured network that connects when asked
    QtObject {
        id: fakeService
        property string name: "Home"
        property string state: "idle"
        property bool connected: false
        property string passphrase
        signal connectRequestFailed(string error)

        function requestConnect() {
            state = "ready"
            connected = true
        }
    }

    TestCase {
        name: "NetworkPage"
        when: windowShown

        property var window

        function initTestCase() {
            const component = Qt.createComponent("../src/qml/glacier-welcome.qml")
            compare(component.status, Component.Ready, component.errorString())
            window = component.createObject(testRoot, {width: 720, height: 1440, visible: true})
            verify(window)
        }

        function cleanupTestCase() {
            window.destroy()
        }

        function pageName() {
            return String(window.pageStack.currentItem).split("_")[0]
        }

        function waitForPage(name) {
            tryVerify(function() { return pageName() === name && !window.pageStack.busy }, 5000,
                      "page " + name + ", not " + pageName())
        }

        function findItem(parent, check) {
            if (!parent) {
                return null
            }
            if (check(parent)) {
                return parent
            }
            const children = parent.children
            for (let i = 0; i < children.length; i++) {
                const found = findItem(children[i], check)
                if (found) {
                    return found
                }
            }
            return null
        }

        function test_connectedGoesOn() {
            window.pageStack.push(Qt.resolvedUrl("../src/qml/pages/NetworkPage.qml"))
            waitForPage("NetworkPage")
            const page = window.pageStack.currentItem
            page.selectedService = fakeService
            page.passwordRequested = true
            const connect = findItem(page, function(it) { return it.text === "Connect" && it.visible })
            verify(connect)
            // The button may sit below the visible part of the page
            connect.clicked()
            waitForPage("SetupTimezonePage")
        }
    }
}
