import QtQuick
import QtQuick.Layouts

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"

Rectangle {
    id: root

    enum Section {
        Home,
        Servers,
        SplitTunneling,
        AddConnection,
        Share,
        Settings
    }

    property int currentIndex: TvNavigationRail.Section.Home
    property bool shareVisible: false
    property Item returnItem: null
    property bool focusInside: false
    property bool redirectPending: false

    signal sectionRequested(int section)
    signal contentRequested()

    objectName: "tvNavigationRail"
    implicitWidth: 192
    color: AmneziaStyle.color.bgSurface

    function containsItem(item) {
        for (let it = item; it; it = it.parent) {
            if (it === root) {
                return true
            }
        }
        return false
    }

    function focusCurrent() {
        root.redirectPending = false
        const current = sectionsRepeater.itemAt(root.currentIndex)
        if (current) {
            current.button.forceActiveFocus(Qt.TabFocusReason)
        }
    }

    function openPendingSection() {
        if (navigationDelay.running) {
            navigationDelay.stop()
            root.sectionRequested(root.currentIndex)
        }
    }

    Connections {
        target: root.Window.window

        function onActiveFocusItemChanged() {
            const item = root.Window.activeFocusItem
            const inside = root.containsItem(item)
            if (inside && !root.focusInside) {
                root.focusInside = true
                const current = sectionsRepeater.itemAt(root.currentIndex)
                if (current && item !== current.button) {
                    root.redirectPending = true
                    Qt.callLater(root.focusCurrent)
                }
            } else if (!inside) {
                root.focusInside = false
                if (item) {
                    root.returnItem = item
                }
            }
        }
    }

    Timer {
        id: navigationDelay

        interval: 150
        onTriggered: root.sectionRequested(root.currentIndex)
    }

    Rectangle {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: 1
        color: AmneziaStyle.color.borderFaint
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 24
        anchors.bottomMargin: 16
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.bottomMargin: 14
            spacing: 10

            Image {
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                source: "qrc:/images/controls/amnezia.svg"
                sourceSize: Qt.size(22, 22)
                fillMode: Image.PreserveAspectFit
            }

            ButtonTextType {
                Layout.fillWidth: true
                text: "AmneziaVPN"
                color: AmneziaStyle.color.textPrimary
            }
        }

        Repeater {
            id: sectionsRepeater

            model: [
                { section: TvNavigationRail.Section.Home, text: qsTr("Home"), icon: "qrc:/images/controls/home.svg" },
                { section: TvNavigationRail.Section.Servers, text: qsTr("Servers"), icon: "qrc:/images/controls/server.svg" },
                { section: TvNavigationRail.Section.SplitTunneling, text: qsTr("Split tunneling"), icon: "qrc:/images/controls/split-tunneling.svg" },
                { section: TvNavigationRail.Section.AddConnection, text: qsTr("Add connection"), icon: "qrc:/images/controls/plus.svg" },
                { section: TvNavigationRail.Section.Share, text: qsTr("Share"), icon: "qrc:/images/controls/share-2.svg" },
                { section: TvNavigationRail.Section.Settings, text: qsTr("Settings"), icon: "qrc:/images/controls/settings.svg" }
            ]

            delegate: Item {
                id: sectionDelegate

                required property var modelData
                required property int index

                readonly property bool isCurrent: root.currentIndex === index
                property alias button: sectionButton

                Layout.fillWidth: true
                Layout.preferredHeight: visible ? sectionButton.implicitHeight : 0
                visible: modelData.section !== TvNavigationRail.Section.Share || root.shareVisible

                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: 4
                    anchors.bottomMargin: 4
                    radius: 16
                    color: AmneziaStyle.color.bgSurfaceAlt
                    visible: sectionDelegate.isCurrent
                }

                ListItemType {
                    id: sectionButton

                    property var consumedArrowKeys: [Qt.Key_Right]

                    anchors.fill: parent
                    leftPadding: 12
                    rightPadding: 8
                    spacing: 10
                    showSeparator: false
                    maximumLineCount: 2
                    text: sectionDelegate.modelData.text
                    icon.source: sectionDelegate.modelData.icon
                    icon.color: sectionDelegate.isCurrent ? AmneziaStyle.color.accentLight : AmneziaStyle.color.iconSecondary

                    Keys.onRightPressed: {
                        root.openPendingSection()
                        root.contentRequested()
                    }

                    onActiveFocusChanged: {
                        if (activeFocus && root.focusInside && !root.redirectPending && root.currentIndex !== sectionDelegate.index) {
                            root.currentIndex = sectionDelegate.index
                            navigationDelay.restart()
                        }
                    }

                    onClicked: {
                        if (root.currentIndex !== sectionDelegate.index || !root.focusInside) {
                            root.currentIndex = sectionDelegate.index
                            navigationDelay.stop()
                            root.sectionRequested(root.currentIndex)
                        } else {
                            root.openPendingSection()
                        }
                        root.contentRequested()
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 16
            spacing: 12

            Rectangle {
                Layout.preferredWidth: 10
                Layout.preferredHeight: 10
                radius: 5
                color: ConnectionController.isConnected ? AmneziaStyle.color.statusSuccess
                                                        : ConnectionController.isConnectionInProgress ? AmneziaStyle.color.accentDefault
                                                                                                      : AmneziaStyle.color.bgPanel
            }

            CaptionTextType {
                Layout.fillWidth: true
                text: ConnectionController.isConnected ? qsTr("Connected")
                                                       : ConnectionController.isConnectionInProgress ? qsTr("Connecting...")
                                                                                                     : qsTr("Not connected")
                color: AmneziaStyle.color.textTertiary
                wrapMode: Text.Wrap
            }
        }
    }
}
