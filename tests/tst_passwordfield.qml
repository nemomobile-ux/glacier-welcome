import QtQuick
import QtTest

import "../src/qml/components"

Item {
    width: 720
    height: 200

    PasswordField {
        id: field
        width: parent.width
    }

    TestCase {
        name: "PasswordField"
        when: windowShown

        function test_showPassword() {
            field.text = "secret123"
            compare(field.echoMode, TextInput.Password)
            verify(field.displayText !== "secret123")

            mouseClick(field, field.width - field.height / 2, field.height / 2)
            compare(field.echoMode, TextInput.Normal)
            compare(field.displayText, "secret123")

            mouseClick(field, field.width - field.height / 2, field.height / 2)
            compare(field.echoMode, TextInput.Password)
            compare(field.text, "secret123")
        }

        // The text ends before the icon
        function test_textBesideTheIcon() {
            verify(field.rightPadding >= field.height)
        }
    }
}
