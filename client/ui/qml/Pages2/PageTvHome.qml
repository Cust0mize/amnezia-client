import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "../Components"

PageType {
    id: root

    initialFocusItem: connectButton

    RowLayout {
        anchors.fill: parent
        anchors.margins: 32
        spacing: 32

        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: Math.max(360, root.width * 0.42)
            radius: 20
            color: AmneziaStyle.color.bgSurface
            border.width: 1
            border.color: AmneziaStyle.color.borderFaint

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 28
                spacing: 20

                Item {
                    Layout.fillHeight: true
                }

                ConnectButton {
                    id: connectButton
                    Layout.alignment: Qt.AlignHCenter
                }

                H1TextType {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: ServersUiController.defaultServerName
                    color: AmneziaStyle.color.textPrimary
                    wrapMode: Text.Wrap
                }

                BodyTextType {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: ServersUiController.defaultServerDefaultContainerName
                          + (ServersUiController.defaultServerDescriptionCollapsed !== ""
                             ? " · " + ServersUiController.defaultServerDescriptionCollapsed
                             : "")
                    color: AmneziaStyle.color.textTertiary
                    wrapMode: Text.Wrap
                }

                ButtonType {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 240
                    visible: ServersUiController.isDefaultServerFromApi
                             && ServersUiController.isServerCountrySelectionAvailable(ServersUiController.defaultServerId)
                    text: qsTr("Change country")
                    onClicked: {
                        ServersUiController.setProcessedServerId(ServersUiController.defaultServerId)
                        PageController.goToPage(PageEnum.PageSettingsApiAvailableCountries)
                    }
                }

                Item {
                    Layout.fillHeight: true
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 16

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                H2TextType {
                    Layout.fillWidth: true
                    text: qsTr("Servers")
                    color: AmneziaStyle.color.textPrimary
                }

                ButtonType {
                    text: qsTr("Add from phone")
                    onClicked: PageController.goToPage(PageEnum.PageSetupWizardTvTransfer)
                }
            }

            ListViewType {
                id: serversList

                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8
                clip: true

                model: ServersModel

                delegate: Item {
                    implicitWidth: serversList.width
                    implicitHeight: serverItem.implicitHeight

                    ListItemType {
                        id: serverItem

                        anchors.left: parent.left
                        anchors.right: parent.right

                        readonly property bool isSelected: serverId === ServersUiController.defaultServerId

                        text: name
                        subtitle: ServersUiController.isServerFromApi(serverId) ? serverDescription : hostName
                        trailingIconSource: isSelected ? "qrc:/images/controls/check.svg" : ""
                        icon.source: "qrc:/images/controls/server.svg"
                        icon.color: isSelected ? AmneziaStyle.color.accentLight : AmneziaStyle.color.iconDefault

                        onClicked: {
                            if (ConnectionController.isConnectionInProgress) {
                                PageController.showNotificationMessage(qsTr("Unable to change server while connecting"))
                                return
                            }
                            if (ConnectionController.isConnected) {
                                PageController.showNotificationMessage(qsTr("Disconnect first to switch server"))
                                return
                            }
                            ServersUiController.setDefaultServer(serverId)
                            ServersUiController.setProcessedServerId(serverId)
                        }
                    }
                }
            }
        }
    }
}
