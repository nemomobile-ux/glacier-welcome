// SPDX-License-Identifier: BSD-3-Clause
import QtQml

QtObject {
    signal userInputRequested(var data)
    signal errorReported(string error)

    function sendUserReply(reply) {
    }
}
