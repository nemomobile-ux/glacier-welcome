// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest

// The whole wizard with the fake modules of mock/: every step can go back to the one before it
Item {
    id: testRoot
    width: 720
    height: 1440

    TestCase {
        name: "Navigation"
        when: windowShown

        property var window
        property var controller
        property var welcome

        function initTestCase() {
            const component = Qt.createComponent("../src/qml/glacier-welcome.qml")
            compare(component.status, Component.Ready, component.errorString())
            window = component.createObject(testRoot, {width: 720, height: 1440, visible: true})
            verify(window)
            controller = findChild(window, "setupController")
            welcome = findChild(window, "welcome")
            verify(controller)
            verify(welcome)
            window.requestActivate()
            tryVerify(function() { return window.active })
        }

        function cleanupTestCase() {
            window.destroy()
        }

        // The file name of the current page, e.g. "LanguagePage"
        function pageName() {
            return String(window.pageStack.currentItem).split("_")[0]
        }

        function waitForPage(name) {
            tryVerify(function() { return pageName() === name && !window.pageStack.busy }, 5000,
                      "page " + name + ", not " + pageName())
            waitForRendering(window.pageStack.currentItem)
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

        // Visible with all its parents: the pages below the current one stay in the window
        function shown(item) {
            for (let it = item; it; it = it.parent) {
                if (!it.visible || it.opacity === 0) {
                    return false
                }
            }
            return true
        }

        function clickText(text) {
            const item = findItem(window.pageStack.currentItem, function(it) {
                return (it.text === text || it.label === text) && it.enabled && shown(it)
            })
            verify(item, "item " + text)
            mouseClick(item)
        }

        // The back arrow in the header: the way back also in a language that the user can't read
        function backButton() {
            const icon = findItem(window.contentItem, function(it) {
                return it.source !== undefined && String(it.source).indexOf("chevron-left") !== -1 && shown(it)
            })
            return icon ? icon.parent : null
        }

        function goBack(name) {
            const button = backButton()
            verify(button, "back button on " + pageName())
            mouseClick(button)
            waitForPage(name)
        }

        function test_wizard() {
            waitForPage("WelcomePage")
            mouseClick(window.pageStack.currentItem)
            waitForPage("LanguagePage")
            verify(!backButton())

            // A wrong language, then the right one
            clickText("Deutsch")
            waitForPage("NetworkPage")
            compare(welcome.languages, ["de_DE"])
            goBack("LanguagePage")
            verify(!backButton())
            clickText("English (US)")
            waitForPage("NetworkPage")
            compare(welcome.languages, ["de_DE", "en_US"])

            clickText("Skip")
            waitForPage("SetupTimezonePage")
            goBack("NetworkPage")
            clickText("Skip")
            waitForPage("SetupTimezonePage")
            clickText("Next")
            waitForPage("SetupDatePage")
            goBack("SetupTimezonePage")
            clickText("Next")
            waitForPage("SetupDatePage")
            clickText("Next")
            waitForPage("SetupTimePage")
            goBack("SetupDatePage")
            clickText("Next")
            waitForPage("SetupTimePage")
            clickText("Next")
            waitForPage("SetPasswordPage")
            compare(window.pageStack.depth, 6)

            // Back while the daemon waits for the new code stops the change
            for (const digit of "12345") {
                mouseClick(findChild(window.pageStack.currentItem, "key" + digit))
            }
            mouseClick(findChild(window.pageStack.currentItem, "keyOK"))
            let settings = findChild(window.pageStack.currentItem, "securityCodeSettings")
            compare(settings.changeCalls, 1)
            // The page and its settings object go away with the back step
            let cancelCalls = 0
            settings.cancelCallsChanged.connect(function() { cancelCalls = settings.cancelCalls })
            goBack("SetupTimePage")
            compare(cancelCalls, 1)

            clickText("Next")
            waitForPage("SetPasswordPage")
            clickText("Skip")
            waitForPage("StoragePage")
            goBack("SetPasswordPage")

            // The code is set: the lock step is done, so the next step replaces it
            settings = findChild(window.pageStack.currentItem, "securityCodeSettings")
            settings.changed(null)
            waitForPage("StoragePage")
            compare(window.pageStack.depth, 6)

            // No way back while the storage grows
            clickText("Expand")
            verify(controller.busy)
            verify(!backButton())
            verify(!window.allowExtendedEvents)
            controller.finishExpand()
            waitForPage("AccountPage")
            verify(window.allowExtendedEvents)
            compare(window.pageStack.depth, 6)

            clickText("Skip")
            waitForPage("SetupIsEndPage")
            goBack("AccountPage")

            // The account is created: back goes to the step before the lock and storage steps
            controller.createAccount("jan", "secret123")
            waitForPage("SetupIsEndPage")
            compare(window.pageStack.depth, 6)
            goBack("SetupTimePage")
            clickText("Next")
            waitForPage("SetPasswordPage")
            clickText("Skip")
            waitForPage("SetupIsEndPage")
        }
    }
}
