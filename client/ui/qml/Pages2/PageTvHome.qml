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

    initialFocusItem: serverCard

    readonly property bool isApiServer: ServersUiController.isDefaultServerFromApi

    function openServerSettings() {
        ServersUiController.setProcessedServerId(ServersUiController.defaultServerId)
        if (!root.isApiServer) {
            PageController.goToPage(PageEnum.PageSettingsServerInfo)
            return
        }
        PageController.showBusyIndicator(true)
        const result = SubscriptionUiController.getAccountInfo(ServersUiController.processedServerId, false)
        PageController.showBusyIndicator(false)
        if (result) {
            PageController.goToPage(PageEnum.PageSettingsApiServerInfo)
        }
    }

    function openProtocolSelection() {
        if (ConnectionController.isConnectionInProgress) {
            PageController.showNotificationMessage(qsTr("Unable change protocol while trying to make an active connection"))
            return
        }
        if (ConnectionController.isConnected) {
            PageController.showNotificationMessage(qsTr("Cannot change protocol during active connection"))
            return
        }
        containersSheet.open()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 32
        spacing: 16

        TvServerCard {
            id: serverCard

            Layout.fillWidth: true

            text: ServersUiController.defaultServerName
            subtitle: ServersUiController.defaultServerDefaultContainerName
                      + (ServersUiController.defaultServerDescriptionCollapsed !== ""
                         ? " · " + ServersUiController.defaultServerDescriptionCollapsed
                         : "")
            actionText: ConnectionController.connectionStateText

            onClicked: ConnectionController.connectButtonClicked()
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            TvTileType {
                Layout.fillWidth: true
                Layout.preferredWidth: 1

                visible: !root.isApiServer
                label: qsTr("Protocol")
                text: ServersUiController.defaultServerDefaultContainerName

                onClicked: root.openProtocolSelection()
            }

            TvTileType {
                Layout.fillWidth: true
                Layout.preferredWidth: 1

                visible: root.isApiServer
                label: qsTr("DNS")
                text: SettingsController.isAmneziaDnsEnabled() ? "AmneziaDNS" : SettingsController.primaryDns

                onClicked: PageController.goToPage(PageEnum.PageSettingsDns)
            }

            TvTileType {
                Layout.fillWidth: true
                Layout.preferredWidth: 1

                label: qsTr("Split tunneling")
                text: AppSplitTunnelingController.isSplitTunnelingEnabled || IpSplitTunnelingController.isSplitTunnelingEnabled
                      ? qsTr("On") : qsTr("Off")

                onClicked: PageController.goToPage(PageEnum.PageTvSplitTunneling)
            }

            TvTileType {
                Layout.fillWidth: true
                Layout.preferredWidth: 1

                label: qsTr("KillSwitch")
                text: !SettingsController.isKillSwitchEnabled ? qsTr("Off")
                                                               : SettingsController.strictKillSwitchEnabled ? qsTr("Strict")
                                                                                                            : qsTr("Soft")

                onClicked: PageController.goToPage(PageEnum.PageSettingsKillSwitch)
            }

            TvTileType {
                Layout.fillWidth: true
                Layout.preferredWidth: 1

                label: qsTr("Server settings")
                text: ServersUiController.defaultServerName

                onClicked: root.openServerSettings()
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }

    TvSideSheetType {
        id: containersSheet

        title: qsTr("VPN protocol")

        HomeContainersListView {
            anchors.fill: parent

            onActivated: containersSheet.close()
        }
    }
}
