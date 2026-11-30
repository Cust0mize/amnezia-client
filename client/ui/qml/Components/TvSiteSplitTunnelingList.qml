import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"

ListViewType {
    id: root

    readonly property int currentMode: IpSplitTunnelingController.isSplitTunnelingEnabled ? IpSplitTunnelingController.routeMode : 0
    readonly property bool excludeModeSupported: IpSplitTunnelingController.isExcludeModeSupported()

    signal blockedByConnection()

    function selectMode(mode) {
        if (ConnectionController.isConnected) {
            root.blockedByConnection()
            return
        }
        if (mode === 0) {
            IpSplitTunnelingController.toggleSplitTunneling(false)
            return
        }
        IpSplitTunnelingController.routeMode = mode
        if (!IpSplitTunnelingController.isSplitTunnelingEnabled) {
            IpSplitTunnelingController.toggleSplitTunneling(true)
        }
    }

    model: IpSplitTunnelingModel

    header: ColumnLayout {
        width: root.width
        spacing: 0

        onHeightChanged: {
            if (!root.moving) {
                Qt.callLater(root.positionViewAtBeginning)
            }
        }

        NotificationType {
            Layout.fillWidth: true
            Layout.bottomMargin: 12

            visible: ServersUiController.isDefaultServerDefaultContainerHasSplitTunneling
            text: qsTr("Default server does not support split tunneling function")
        }

        Repeater {
            model: [
                { mode: 0, text: qsTr("Off"), subtitle: qsTr("All traffic goes through the VPN"), supported: true },
                { mode: 1, text: qsTr("Only listed sites use VPN"), subtitle: qsTr("Only the sites listed here will be accessed through the VPN"), supported: true },
                { mode: 2, text: qsTr("Listed sites bypass VPN"),
                  subtitle: root.excludeModeSupported ? qsTr("Addresses from the list should not be accessed via VPN")
                                                      : qsTr("Requires Android 13 or later. This TV cannot exclude addresses from the VPN"),
                  supported: root.excludeModeSupported }
            ]

            delegate: RadioItemType {
                required property var modelData

                Layout.fillWidth: true
                text: modelData.text
                subtitle: modelData.subtitle
                enabled: modelData.supported
                checked: root.currentMode === modelData.mode

                onClicked: root.selectMode(modelData.mode)
            }
        }

        SectionHeaderType {
            Layout.fillWidth: true
            Layout.topMargin: 16
            Layout.bottomMargin: 8

            headerText: qsTr("Sites") + " · " + root.count
        }

        ListItemType {
            Layout.fillWidth: true

            text: qsTr("Add website or IP")
            icon.source: "qrc:/images/controls/plus.svg"
            icon.color: AmneziaStyle.color.accentLight

            onClicked: siteKeyboard.openWith(qsTr("website or IP"), "")
        }
    }

    delegate: ListItemType {
        width: root.width

        text: url
        subtitle: ip
        trailingIconSource: "qrc:/images/controls/trash.svg"

        onClicked: {
            const siteIndex = index
            Dialogs.askQuestion(qsTr("Remove ") + url + "?", "", qsTr("Continue"), qsTr("Cancel"),
                                function() { IpSplitTunnelingController.removeSite(siteIndex) }, function() {})
        }
    }

    footer: ColumnLayout {
        width: root.width
        spacing: 0

        ListItemType {
            Layout.fillWidth: true
            Layout.topMargin: 16

            visible: root.count > 0
            destructive: true
            text: qsTr("Clear site list")
            icon.source: "qrc:/images/controls/trash-2.svg"
            icon.color: AmneziaStyle.color.statusDestructive

            onClicked: Dialogs.askQuestion(qsTr("Clear site list?"), qsTr("All sites will be removed from list."),
                                           qsTr("Continue"), qsTr("Cancel"),
                                           function() { IpSplitTunnelingController.removeSites() }, function() {})
        }
    }

    TvKeyboardType {
        id: siteKeyboard

        onAccepted: function(text) {
            if (text.trim() !== "") {
                IpSplitTunnelingController.addSite(text.trim())
            }
        }
    }
}
