import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "TextTypes"
import "../Config"

Popup {
    id: root

    property string title
    default property alias sheetData: sheetContent.data

    parent: Overlay.overlay
    x: parent ? parent.width - width : 0
    y: 0
    width: Math.min(400, parent ? parent.width * 0.45 : 400)
    height: parent ? parent.height : 0

    modal: true
    focus: true
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    onOpened: Qt.callLater(GC.focusInitialItem, sheetContent)

    Overlay.modal: Rectangle {
        color: AmneziaStyle.color.bgOverlay
    }

    background: Rectangle {
        color: AmneziaStyle.color.bgSurfaceAlt

        Rectangle {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            width: 1
            color: AmneziaStyle.color.borderFaint
        }
    }

    contentItem: ColumnLayout {
        spacing: 16

        H2TextType {
            Layout.fillWidth: true
            Layout.topMargin: 32
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            text: root.title
            color: AmneziaStyle.color.textPrimary
            wrapMode: Text.Wrap
        }

        Item {
            id: sheetContent

            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
