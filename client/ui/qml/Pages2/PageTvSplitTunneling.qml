import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Components"

PageType {
    id: root

    property int initialTab: 0

    initialFocusItem: tabs.currentItem

    function modeLabel(enabled) {
        return enabled ? qsTr("on") : qsTr("off")
    }

    function showConnectionWarning() {
        PageController.showNotificationMessage(qsTr("Cannot change split tunneling settings during active connection"))
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 28
        anchors.leftMargin: 32
        anchors.rightMargin: 32
        spacing: 0

        H1TextType {
            Layout.fillWidth: true
            text: qsTr("Split tunneling")
            color: AmneziaStyle.color.textPrimary
            wrapMode: Text.Wrap
        }

        BodyTextType {
            Layout.fillWidth: true
            Layout.topMargin: 6
            text: qsTr("Choose what goes through the VPN and what goes directly")
            color: AmneziaStyle.color.textTertiary
            wrapMode: Text.Wrap
        }

        TabsType {
            id: tabs

            currentIndex: root.initialTab

            Layout.topMargin: 20
            Layout.bottomMargin: 12

            TabButtonType {
                text: qsTr("Apps") + " · " + root.modeLabel(AppSplitTunnelingController.isSplitTunnelingEnabled)
            }

            TabButtonType {
                text: qsTr("Sites") + " · " + root.modeLabel(IpSplitTunnelingController.isSplitTunnelingEnabled)
            }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true

            currentIndex: tabs.currentIndex

            TvAppSplitTunnelingList {
                onBlockedByConnection: root.showConnectionWarning()
            }

            TvSiteSplitTunnelingList {
                onBlockedByConnection: root.showConnectionWarning()
            }
        }
    }
}
