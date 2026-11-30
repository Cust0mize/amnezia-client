import QtQuick
import QtQuick.Controls.impl
import QtQuick.Layouts

import Style 1.0

import "../Controls2/TextTypes"

Rectangle {
    id: root

    property bool navigationFocused: false
    property bool navigationAvailable: true

    readonly property var hints: root.navigationFocused
                                 ? [ { key: "▲ ▼", icon: "", iconRotation: 0, text: qsTr("Section") },
                                     { key: "OK", icon: "", iconRotation: 0, text: qsTr("Open") } ]
                                 : [ { key: "OK", icon: "", iconRotation: 0, text: qsTr("Select") },
                                     { key: "", icon: "qrc:/images/controls/arrow-left.svg", iconRotation: 0, text: qsTr("Back") },
                                     { key: "", icon: "qrc:/images/controls/chevron-right.svg", iconRotation: 180, text: qsTr("Menu"), navigationOnly: true } ]

    implicitHeight: 40
    color: AmneziaStyle.color.bgBase

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 1
        color: AmneziaStyle.color.borderFaint
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        spacing: 20

        Repeater {
            model: root.hints

            delegate: RowLayout {
                required property var modelData

                spacing: 8
                visible: !modelData.navigationOnly || root.navigationAvailable

                Rectangle {
                    Layout.preferredHeight: 22
                    Layout.preferredWidth: Math.max(22, keyLabel.implicitWidth + 12)
                    radius: 6
                    color: AmneziaStyle.color.bgSheet
                    border.width: 1
                    border.color: AmneziaStyle.color.borderMedium

                    CaptionTextType {
                        id: keyLabel

                        anchors.centerIn: parent
                        visible: modelData.key !== ""
                        text: modelData.key
                        color: AmneziaStyle.color.textSecondary
                    }

                    IconImage {
                        anchors.centerIn: parent
                        width: 14
                        height: 14
                        visible: modelData.icon !== ""
                        source: modelData.icon
                        sourceSize: Qt.size(14, 14)
                        rotation: modelData.iconRotation
                        color: AmneziaStyle.color.textSecondary
                    }
                }

                CaptionTextType {
                    text: modelData.text
                    color: AmneziaStyle.color.textQuaternary
                }
            }
        }

        Item {
            Layout.fillWidth: true
        }
    }
}
