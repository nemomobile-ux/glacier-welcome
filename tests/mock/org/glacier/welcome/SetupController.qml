// SPDX-License-Identifier: BSD-3-Clause
import QtQml

// The test finishes the operations with the finish functions
QtObject {
    objectName: "setupController"
    property bool busy: false
    property bool canExpand: true
    property real rootSize: 4e9
    property real freeSize: 3e9
    property bool accountNeeded: true
    property string timeZone: "UTC"

    signal storageExpanded(string error)
    signal accountCreated(string error)
    signal timeChanged(string error)
    signal setupFinished(string error)

    function isValidName(name) {
        return /^[a-z][a-z0-9_-]*$/.test(name)
    }

    function isValidPassword(password) {
        return password.length >= 8
    }

    function expandStorage() {
        busy = true
    }

    function finishExpand() {
        canExpand = false
        busy = false
        storageExpanded("")
    }

    function createAccount(name, password) {
        accountNeeded = false
        accountCreated("")
    }

    function setLanguage(locale) {
    }

    function setTimeZone(zone) {
        timeZone = zone
    }

    function setDate(date) {
    }

    function setTime(hour, minute) {
    }

    function finishSetup() {
    }
}
