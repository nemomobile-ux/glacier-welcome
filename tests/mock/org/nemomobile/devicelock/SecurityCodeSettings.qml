// SPDX-License-Identifier: BSD-3-Clause
import QtQml

// Records the calls; the test sends the daemon's answers
QtObject {
    property bool set: false
    property int changeCalls: 0
    property int cancelCalls: 0

    signal changed(var authenticationToken)
    signal changeAborted()

    function change(challengeCode) {
        changeCalls++
    }

    function cancel() {
        cancelCalls++
    }
}
