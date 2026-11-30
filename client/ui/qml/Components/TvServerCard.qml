import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"

AbstractButton {
    id: root

    property string subtitle
    property string actionText

    readonly property bool connected: ConnectionController.isConnected
    readonly property bool inProgress: ConnectionController.isConnectionInProgress

    implicitHeight: Math.max(200, contentItem.implicitHeight + topPadding + bottomPadding)

    padding: 28
    focusPolicy: Qt.TabFocus
    hoverEnabled: true

    Accessible.name: root.text + ", " + statusText.text

    Keys.onEnterPressed: root.click()
    Keys.onReturnPressed: root.click()

    background: Rectangle {
        radius: 24
        color: AmneziaStyle.color.bgSurface
        border.width: root.connected ? 2 : 0
        border.color: AmneziaStyle.color.accentDark

        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: root.connected ? AmneziaStyle.color.accentDeep : AmneziaStyle.color.bgSurface
            }

            GradientStop {
                position: 1
                color: AmneziaStyle.color.bgSurface
            }
        }

        FocusRingType {
            radius: 24
            visible: root.visualFocus
        }
    }

    contentItem: ColumnLayout {
        spacing: 6

        H1TextType {
            Layout.fillWidth: true
            text: root.text
            color: AmneziaStyle.color.textPrimary
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }

        BodyTextType {
            Layout.fillWidth: true
            text: root.subtitle
            color: AmneziaStyle.color.textTertiary
            wrapMode: Text.Wrap
        }

        Item {
            Layout.fillHeight: true
            Layout.minimumHeight: 12
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 10
                Layout.preferredHeight: 10
                radius: 5
                color: root.connected ? AmneziaStyle.color.statusSuccess
                                      : root.inProgress ? AmneziaStyle.color.accentDefault
                                                        : AmneziaStyle.color.bgPanel
            }

            ButtonTextType {
                id: statusText

                Layout.fillWidth: true
                text: root.connected ? qsTr("Connected")
                                     : root.inProgress ? qsTr("Connecting...")
                                                       : qsTr("Not connected")
                color: root.connected ? AmneziaStyle.color.statusSuccess
                                      : root.inProgress ? AmneziaStyle.color.accentLight
                                                        : AmneziaStyle.color.textTertiary
            }

            Rectangle {
                Layout.preferredHeight: 32
                Layout.preferredWidth: actionLabel.implicitWidth + 28
                radius: 16
                color: AmneziaStyle.color.bgAction
                visible: root.visualFocus

                ButtonTextType {
                    id: actionLabel

                    anchors.centerIn: parent
                    text: "OK · " + root.actionText
                    color: AmneziaStyle.color.textInverted
                }
            }
        }
    }
}
