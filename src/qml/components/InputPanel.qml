/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import QtQuick.Controls as QQC
import Nemo
import Nemo.Controls

// The keyboard of the wizard. The wizard runs without a compositor, so the keyboard of the system can't show its window.
// It has the letters, digits and signs of ASCII, which is enough for user names and passwords.
Rectangle {
    id: inputPanel

    // The item with the keyboard focus, see Window.activeFocusItem
    property Item focusItem: null
    property Item _field: null
    property int _position: 0 // A field with an input mask moves its cursor when it loses the focus
    property bool _shift: false
    property bool _symbols: false
    readonly property bool _digitsOnly: _field !== null && (_field.inputMethodHints & Qt.ImhDigitsOnly) !== 0
    readonly property var _rows: _digitsOnly ? ["123", "456", "789", "0"]
                                             : _symbols ? ["1234567890", "@#$%&*-+=_", "()[]{}<>/\\", "!?;:'\"`~^|"]
                                                        : ["1234567890", "qwertyuiop", "asdfghjkl", "zxcvbnm"]

    height: visible ? keys.height + Theme.itemSpacingSmall * 2 : 0
    color: Theme.fillDarkColor
    visible: _field !== null

    onFocusItemChanged: {
        if (_isTextField(focusItem)) {
            hideTimer.stop()
            _position = focusItem.cursorPosition
            if (focusItem !== _field) {
                _shift = false
                _symbols = false
                _field = focusItem
                showFieldTimer.restart()
            }
        } else {
            // A touch takes the focus from the text field, also a touch on a key, which then gives it back.
            hideTimer.restart()
        }
    }

    function _isTextField(item) {
        return item !== null && item.cursorPosition !== undefined && item.inputMethodHints !== undefined && !item.readOnly
    }

    function _press(key) {
        const field = inputPanel._field
        if (field === null) {
            return
        }
        const position = inputPanel._position
        if (key === "hide") {
            field.focus = false
            return
        }
        field.forceActiveFocus()
        field.cursorPosition = position
        if (key === "shift") {
            inputPanel._shift = !inputPanel._shift
        } else if (key === "symbols") {
            inputPanel._symbols = !inputPanel._symbols
        } else if (key === "backspace") {
            if (position > 0) {
                field.remove(position - 1, position)
                field.cursorPosition = position - 1
            }
        } else if (key !== "") {
            field.insert(position, inputPanel._shift ? key.toUpperCase() : key)
            // insert() doesn't move the cursor of a field with an input mask; the next digit goes after the separator
            if (field.inputMask) {
                field.cursorPosition = field.text.charAt(position + 1) === ":" ? position + 2 : position + 1
            }
            inputPanel._shift = false
        }
    }

    // Scrolls the page so that the keyboard doesn't cover the text field
    function _showField() {
        let flickable = _field
        while (flickable && flickable.contentY === undefined) {
            flickable = flickable.parent
        }
        if (!flickable) {
            return
        }
        const top = _field.mapToItem(flickable.contentItem, 0, 0).y
        const bottom = top + _field.height + Theme.itemSpacingLarge
        if (bottom > flickable.contentY + flickable.height) {
            flickable.contentY = bottom - flickable.height
        } else if (top < flickable.contentY) {
            flickable.contentY = top
        }
    }

    Connections {
        target: inputPanel._field
        function onCursorPositionChanged() {
            if (inputPanel._field.activeFocus) {
                inputPanel._position = inputPanel._field.cursorPosition
            }
        }
    }

    Timer {
        id: hideTimer
        interval: 400 // The page moves when the keyboard hides, but not while a finger presses a button on it
        onTriggered: inputPanel._field = null
    }

    Timer {
        id: showFieldTimer
        interval: 100 // The page has its new height then
        onTriggered: {
            if (inputPanel._field !== null) {
                inputPanel._showField()
            }
        }
    }

    // Touches between the keys don't reach the page, and the text field keeps the focus
    QQC.AbstractButton {
        anchors.fill: parent
        focusPolicy: Qt.NoFocus
        onPressed: inputPanel._press("")
    }

    // Nemo's window takes the focus from the text field after a tap outside it, but not after a tap on a button that
    // doesn't take the focus itself
    component Key: QQC.AbstractButton {
        id: keyItem

        property string key
        property string label: key
        property string iconName: ""
        property bool active: false

        objectName: "key-" + key
        height: Theme.itemHeightLarge
        focusPolicy: Qt.NoFocus
        autoRepeat: key === "backspace"
        onPressed: inputPanel._press(keyItem.key)

        background: Rectangle {
            radius: Theme.itemSpacingExtraSmall
            color: keyItem.pressed || keyItem.active ? Theme.accentColor : Theme.fillColor
        }

        contentItem: Item {
            Text {
                anchors.centerIn: parent
                visible: keyItem.iconName === ""
                text: keyItem.label
                color: Theme.textColor
                font.pixelSize: Theme.fontSizeLarge
            }

            // The fonts of the images have no signs for backspace and the other function keys
            NemoIcon {
                objectName: "icon-" + keyItem.key
                anchors.centerIn: parent
                visible: keyItem.iconName !== ""
                height: Theme.fontSizeLarge
                width: height
                fillMode: Image.PreserveAspectFit
                source: visible ? "image://theme/" + keyItem.iconName : ""
            }
        }
    }

    Column {
        id: keys
        x: Theme.itemSpacingSmall
        y: Theme.itemSpacingSmall
        width: parent.width - Theme.itemSpacingSmall * 2
        spacing: Theme.itemSpacingSmall

        readonly property int columns: inputPanel._digitsOnly ? 3 : 10
        readonly property real keyWidth: (width - spacing * (columns - 1)) / columns

        Repeater {
            model: inputPanel._rows
            Row {
                id: keyRow
                required property string modelData
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: keys.spacing
                Repeater {
                    model: keyRow.modelData.split("")
                    Key {
                        required property string modelData
                        width: keys.keyWidth
                        key: modelData
                        label: inputPanel._shift ? modelData.toUpperCase() : modelData
                    }
                }
            }
        }

        Row {
            id: lastRow
            spacing: keys.spacing
            // Seven keys; the space bar takes the rest
            readonly property real wideKey: (keys.width - spacing * 6) / 8

            Key {
                key: "shift"
                iconName: "arrow-up"
                active: inputPanel._shift
                enabled: !inputPanel._digitsOnly && !inputPanel._symbols
                opacity: enabled ? 1 : 0.3
                width: lastRow.wideKey
            }
            Key {
                key: "symbols"
                label: inputPanel._symbols ? "abc" : "#?"
                enabled: !inputPanel._digitsOnly
                opacity: enabled ? 1 : 0.3
                width: lastRow.wideKey
            }
            Key {
                key: ","
                enabled: !inputPanel._digitsOnly
                opacity: enabled ? 1 : 0.3
                width: lastRow.wideKey
            }
            Key {
                key: " "
                enabled: !inputPanel._digitsOnly
                opacity: enabled ? 1 : 0.3
                width: lastRow.wideKey * 2
            }
            Key {
                key: "."
                enabled: !inputPanel._digitsOnly
                opacity: enabled ? 1 : 0.3
                width: lastRow.wideKey
            }
            Key {
                key: "backspace"
                iconName: "backspace"
                width: lastRow.wideKey
            }
            Key {
                key: "hide"
                iconName: "chevron-down"
                width: lastRow.wideKey
            }
        }
    }
}
