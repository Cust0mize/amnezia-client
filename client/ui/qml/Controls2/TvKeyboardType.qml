import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "TextTypes"

Popup {
    id: root

    property string title
    property string text
    property bool secret: false
    property bool upperCase: false

    readonly property var keyRows: [
        "1234567890-",
        "qwertyuiop/",
        "asdfghjkl:_",
        "zxcvbnm.,@="
    ]

    signal accepted(string text)

    function openWith(title, initialText) {
        root.title = title
        root.text = initialText || ""
        root.upperCase = false
        root.open()
    }

    function typeText(value) {
        root.text += value
    }

    function erase() {
        root.text = root.text.slice(0, -1)
    }

    function accept() {
        const value = root.text
        root.close()
        root.accepted(value)
    }

    parent: Overlay.overlay
    x: 0
    y: parent ? parent.height - height : 0
    width: parent ? parent.width : 0

    modal: true
    focus: true
    padding: 24
    topPadding: 20
    closePolicy: Popup.CloseOnEscape

    onOpened: Qt.callLater(function() { keysGrid.children[0].forceActiveFocus(Qt.TabFocusReason) })

    Overlay.modal: Rectangle {
        color: AmneziaStyle.color.bgOverlay
    }

    background: Rectangle {
        color: AmneziaStyle.color.bgSurfaceAlt

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: AmneziaStyle.color.borderFaint
        }
    }

    contentItem: ColumnLayout {
        spacing: 12

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Backspace) {
                root.erase()
                event.accepted = true
            } else if (event.text.length === 1 && event.text >= " " && event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter) {
                root.typeText(event.text)
                event.accepted = true
            }
        }

        CaptionTextType {
            Layout.fillWidth: true
            text: root.title
            color: AmneziaStyle.color.textTertiary
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            radius: 12
            color: AmneziaStyle.color.bgField
            border.width: 2
            border.color: AmneziaStyle.color.accentLight

            BodyTextType {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                text: root.secret ? "•".repeat(root.text.length) : root.text
                color: AmneziaStyle.color.textPrimary
                elide: Text.ElideLeft
            }
        }

        GridLayout {
            id: keysGrid

            Layout.fillWidth: true
            columns: 11
            columnSpacing: 6
            rowSpacing: 6

            Repeater {
                model: root.keyRows.join("").split("")

                delegate: TvKeyType {
                    required property string modelData

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    text: root.upperCase ? modelData.toUpperCase() : modelData
                    onClicked: root.typeText(text)
                }
            }

            TvKeyType {
                Layout.fillWidth: true
                Layout.columnSpan: 2
                Layout.preferredWidth: 2
                text: root.upperCase ? "abc" : "ABC"
                secondary: true
                onClicked: root.upperCase = !root.upperCase
            }

            TvKeyType {
                Layout.fillWidth: true
                Layout.columnSpan: 2
                Layout.preferredWidth: 2
                text: "vpn://"
                secondary: true
                onClicked: root.typeText(text)
            }

            TvKeyType {
                Layout.fillWidth: true
                Layout.columnSpan: 3
                Layout.preferredWidth: 3
                text: qsTr("Space")
                onClicked: root.typeText(" ")
            }

            TvKeyType {
                Layout.fillWidth: true
                Layout.columnSpan: 2
                Layout.preferredWidth: 2
                text: qsTr("Delete")
                secondary: true
                onClicked: root.erase()
            }

            TvKeyType {
                Layout.fillWidth: true
                Layout.columnSpan: 2
                Layout.preferredWidth: 2
                text: qsTr("Done")
                primary: true
                onClicked: root.accept()
            }
        }
    }
}
