import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"

Rectangle {
    id: root

    property int currentIndex: 0

    signal homeSelected()
    signal addConfigSelected()
    signal appsSelected()
    signal settingsSelected()

    implicitWidth: 248
    color: AmneziaStyle.color.bgSurface

    Rectangle {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: 1
        color: AmneziaStyle.color.borderFaint
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 16
            spacing: 12

            Image {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                source: "qrc:/images/controls/amnezia.svg"
                fillMode: Image.PreserveAspectFit
            }

            H2TextType {
                Layout.fillWidth: true
                text: "AmneziaVPN"
                color: AmneziaStyle.color.textPrimary
            }
        }

        ListItemType {
            id: homeItem
            Layout.fillWidth: true
            text: qsTr("Home")
            icon.source: "qrc:/images/controls/home.svg"
            icon.color: root.currentIndex === 0 ? AmneziaStyle.color.accentLight : AmneziaStyle.color.iconDefault
            onClicked: {
                root.currentIndex = 0
                root.homeSelected()
            }
        }

        ListItemType {
            id: addConfigItem
            Layout.fillWidth: true
            text: qsTr("Send from phone")
            icon.source: "qrc:/images/controls/monitor.svg"
            icon.color: root.currentIndex === 1 ? AmneziaStyle.color.accentLight : AmneziaStyle.color.iconDefault
            onClicked: {
                root.currentIndex = 1
                root.addConfigSelected()
            }
        }

        ListItemType {
            id: appsItem
            Layout.fillWidth: true
            text: qsTr("Apps")
            icon.source: "qrc:/images/controls/app.svg"
            icon.color: root.currentIndex === 2 ? AmneziaStyle.color.accentLight : AmneziaStyle.color.iconDefault
            onClicked: {
                root.currentIndex = 2
                root.appsSelected()
            }
        }

        ListItemType {
            id: settingsItem
            Layout.fillWidth: true
            text: qsTr("Settings")
            icon.source: "qrc:/images/controls/settings.svg"
            icon.color: root.currentIndex === 3 ? AmneziaStyle.color.accentLight : AmneziaStyle.color.iconDefault
            onClicked: {
                root.currentIndex = 3
                root.settingsSelected()
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
