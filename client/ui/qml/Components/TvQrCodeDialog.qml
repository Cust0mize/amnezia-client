import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"

Popup {
    id: root

    property string text
    readonly property string image: root.text !== "" ? PageController.qrCodeImage(root.text) : ""

    function showText(text) {
        root.text = text
        root.open()
    }

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(520, parent ? parent.width - 64 : 520)

    modal: true
    focus: true
    padding: 32
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    onOpened: Qt.callLater(function() { closeButton.forceActiveFocus(Qt.TabFocusReason) })

    Overlay.modal: Rectangle {
        color: AmneziaStyle.color.bgOverlay
    }

    background: Rectangle {
        radius: 24
        color: AmneziaStyle.color.bgSurfaceAlt
    }

    contentItem: ColumnLayout {
        spacing: 16

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 240
            Layout.preferredHeight: 240
            radius: 16
            color: AmneziaStyle.color.bgStaticWhite
            visible: root.image !== ""

            Image {
                anchors.fill: parent
                anchors.margins: 14
                source: root.image
                fillMode: Image.PreserveAspectFit
                smooth: false
            }
        }

        BodyTextType {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.image !== "" ? qsTr("Scan the code with your phone to open it") : qsTr("This text is too long for a QR code")
            color: AmneziaStyle.color.textSecondary
            wrapMode: Text.Wrap
        }

        CaptionTextType {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.text
            color: AmneziaStyle.color.textTertiary
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 3
            elide: Text.ElideRight
        }

        ButtonType {
            id: closeButton

            Layout.fillWidth: true
            text: qsTr("Close")
            variant: ButtonType.Secondary

            onClicked: root.close()
        }
    }
}
