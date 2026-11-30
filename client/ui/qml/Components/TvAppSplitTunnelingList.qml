import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import SortFilterProxyModel 0.2

import InstalledAppsModel 1.0
import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"

ListViewType {
    id: root

    property bool showSystemApps: false
    property int appsRevision: 0

    readonly property int currentMode: AppSplitTunnelingController.isSplitTunnelingEnabled ? AppSplitTunnelingController.routeMode : 0

    signal blockedByConnection()

    function selectMode(mode) {
        if (ConnectionController.isConnected) {
            root.blockedByConnection()
            return
        }
        if (mode === 0) {
            AppSplitTunnelingController.toggleSplitTunneling(false)
            return
        }
        AppSplitTunnelingController.routeMode = mode
        if (!AppSplitTunnelingController.isSplitTunnelingEnabled) {
            AppSplitTunnelingController.toggleSplitTunneling(true)
        }
    }

    Component.onCompleted: {
        PageController.showBusyIndicator(true)
        installedAppsModel.updateModel()
        PageController.showBusyIndicator(false)
    }

    Connections {
        target: AppSplitTunnelingController

        function onAppsChanged() {
            root.appsRevision++
        }
    }

    InstalledAppsModel {
        id: installedAppsModel
    }

    model: SortFilterProxyModel {
        sourceModel: installedAppsModel
        filters: ValueFilter {
            enabled: !root.showSystemApps
            roleName: "isLaunchable"
            value: true
        }
    }

    header: ColumnLayout {
        width: root.width
        spacing: 0

        onHeightChanged: {
            if (!root.moving) {
                Qt.callLater(root.positionViewAtBeginning)
            }
        }

        Repeater {
            model: [
                { mode: 0, text: qsTr("Off"), subtitle: qsTr("All apps use the VPN") },
                { mode: 1, text: qsTr("Only selected apps use VPN"), subtitle: qsTr("Only the apps from the list should have access via VPN") },
                { mode: 2, text: qsTr("Selected apps bypass VPN"), subtitle: qsTr("Apps from the list should not have access via VPN") }
            ]

            delegate: RadioItemType {
                required property var modelData

                Layout.fillWidth: true
                text: modelData.text
                subtitle: modelData.subtitle
                checked: root.currentMode === modelData.mode

                onClicked: root.selectMode(modelData.mode)
            }
        }

        SwitchRowType {
            Layout.fillWidth: true
            Layout.topMargin: 16
            Layout.bottomMargin: 8

            text: qsTr("Show system apps")
            descriptionText: qsTr("Services without an icon on the TV home screen")
            checked: root.showSystemApps

            onToggled: root.showSystemApps = checked
        }

        SectionHeaderType {
            Layout.fillWidth: true
            Layout.topMargin: 8
            Layout.bottomMargin: 8

            headerText: qsTr("Apps on this TV")
        }
    }

    delegate: CheckBoxType {
        id: appCheckBox

        readonly property bool isAdded: root.appsRevision >= 0 && AppSplitTunnelingController.isAppAdded(packageName)

        width: root.width

        text: appName
        enabled: root.currentMode !== 0
        checked: isAdded

        onToggled: {
            const added = checked
            checked = Qt.binding(function() { return appCheckBox.isAdded })
            if (ConnectionController.isConnected) {
                root.blockedByConnection()
                return
            }
            AppSplitTunnelingController.setAppAdded(appName, packageName, added)
        }
    }
}
