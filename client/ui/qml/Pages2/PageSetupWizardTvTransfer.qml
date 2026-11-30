import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"

PageType {
    id: root

    initialFocusItem: retryButton

    readonly property bool isWideLayout: root.width >= 720

    Component.onCompleted: {
        LanImportController.startReceiving()
    }

    Component.onDestruction: {
        LanImportController.stopReceiving()
    }

    Connections {
        target: LanImportController

        function onConfigReceived(data, fileName) {
            if (fileName.toLowerCase().endsWith(".backup")) {
                PageController.showBusyIndicator(true)
                Qt.callLater(function() {
                    SettingsController.restoreAppConfigFromData(data)
                    PageController.showBusyIndicator(false)
                })
                return
            }

            if (ImportController.extractConfigFromData(data)) {
                PageController.goToPage(PageEnum.PageSetupWizardViewConfig)
            } else {
                LanImportController.startReceiving()
            }
        }

        function onTimedOut() {
            PageController.showNotificationMessage(qsTr("Transfer session expired. Press Restart to generate a new code."))
        }
    }

    FlickableType {
        id: flickable

        anchors.top: parent.top
        contentHeight: Math.max(content.implicitHeight, flickable.height)

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: flickable.contentHeight
            spacing: 0

            NavigationBarType {
                Layout.fillWidth: true

                title: qsTr("Send from phone or PC")
                description: qsTr("Scan the QR code or open the address in a browser on the same Wi-Fi network")
                backButtonVisible: root.stackView !== null && root.stackView.depth > 1
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: root.isWideLayout ? 32 : 16
                columns: root.isWideLayout ? 2 : 1
                columnSpacing: 32
                rowSpacing: 20

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                    Layout.preferredWidth: root.isWideLayout ? 300 : 240
                    Layout.preferredHeight: root.isWideLayout ? 300 : 240
                    radius: 20
                    color: AmneziaStyle.color.bgStaticWhite
                    visible: LanImportController.isRunning && LanImportController.qrCodeImage !== ""

                    Image {
                        anchors.fill: parent
                        anchors.margins: 16
                        source: LanImportController.qrCodeImage
                        fillMode: Image.PreserveAspectFit
                        smooth: false
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 14

                    H2TextType {
                        Layout.fillWidth: true
                        text: LanImportController.isRunning
                              ? qsTr("Waiting for config from your device")
                              : qsTr("Receiver is not running")
                        wrapMode: Text.Wrap
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: addressCol.implicitHeight + 24
                        radius: 14
                        color: AmneziaStyle.color.bgSurfaceAlt
                        border.width: 1
                        border.color: AmneziaStyle.color.borderFaint
                        visible: LanImportController.isRunning

                        ColumnLayout {
                            id: addressCol
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 8

                            SmallTextType {
                                Layout.fillWidth: true
                                text: qsTr("Address")
                                color: AmneziaStyle.color.textTertiary
                            }

                            H2TextType {
                                Layout.fillWidth: true
                                text: LanImportController.shortUrl
                                color: AmneziaStyle.color.textAccent
                                wrapMode: Text.WrapAnywhere
                            }

                            SmallTextType {
                                Layout.fillWidth: true
                                text: qsTr("PIN code (if opening manually)")
                                color: AmneziaStyle.color.textTertiary
                            }

                            H1TextType {
                                Layout.fillWidth: true
                                text: LanImportController.pin
                                color: AmneziaStyle.color.textPrimary
                            }
                        }
                    }

                    BodyTextType {
                        Layout.fillWidth: true
                        visible: LanImportController.errorText !== ""
                        text: LanImportController.errorText
                        color: AmneziaStyle.color.statusDestructive
                        wrapMode: Text.Wrap
                    }

                    CaptionTextType {
                        Layout.fillWidth: true
                        text: qsTr("If the page does not open on your phone, check that both devices are on the same Wi-Fi and temporarily disable VPN on the phone.")
                        color: AmneziaStyle.color.textTertiary
                        wrapMode: Text.Wrap
                    }

                    ButtonType {
                        id: retryButton

                        Layout.fillWidth: true
                        Layout.maximumWidth: 320
                        Layout.topMargin: 8

                        text: LanImportController.isRunning ? qsTr("Generate new code") : qsTr("Start receiving")

                        onClicked: {
                            LanImportController.startReceiving()
                        }
                    }
                }
            }
        }
    }
}
