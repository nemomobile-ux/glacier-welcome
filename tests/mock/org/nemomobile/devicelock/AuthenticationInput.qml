// SPDX-License-Identifier: BSD-3-Clause
import QtQml

// Records the entered codes; the test sends the daemon's answers
QtObject {
    // Same order as NemoDeviceLock::AuthenticationInput
    enum Feedback {
        Authorize,
        EnterSecurityCode,
        EnterNewSecurityCode,
        RepeatNewSecurityCode,
        SuggestSecurityCode,
        SecurityCodesDoNotMatch,
        SecurityCodeInHistory,
        SecurityCodeExpired,
        SecurityCodeDueToExpire,
        PartialPrint,
        PrintIsUnclear,
        SensorIsDirty,
        SwipeFaster,
        SwipeSlower,
        UnrecognizedFinger,
        IncorrectSecurityCode,
        ContactSupport,
        TemporarilyLocked,
        PermanentlyLocked,
        UnlockToPerformOperation,
        SecurityCodeRequiredAfterReboot,
        UnrecognizedFingerLimitExceeded,
        NewSecurityCodeTooShort,
        NewSecurityCodeTooLong
    }

    property bool active: false
    property bool registered: false
    property int minimumCodeLength: 5
    property int maximumCodeLength: 42
    property var enteredCodes: []

    signal authenticationStarted(int feedback, var data)
    signal authenticationUnavailable(int error)
    signal authenticationEnded(bool confirmed)
    signal feedback(int feedback, var data)
    signal error(int error)

    function enterSecurityCode(code) {
        enteredCodes = enteredCodes.concat([code])
    }
}
