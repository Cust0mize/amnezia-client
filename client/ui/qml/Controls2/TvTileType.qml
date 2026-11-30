import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "TextTypes"

AbstractButton {
    id: root

    property string label

    implicitWidth: 160
    implicitHeight: Math.max(76, contentItem.implicitHeight + topPadding + bottomPadding)

    padding: 14
    leftPadding: 16
    rightPadding: 16
    focusPolicy: Qt.TabFocus
    hoverEnabled: true

    Accessible.name: root.label + " " + root.text

    Keys.onEnterPressed: root.click()
    Keys.onReturnPressed: root.click()

    background: Rectangle {
        radius: 16
        color: root.visualFocus || root.hovered ? AmneziaStyle.color.bgSheet : AmneziaStyle.color.bgSurface

        FocusRingType {
            radius: 16
            visible: root.visualFocus
        }
    }

    contentItem: ColumnLayout {
        spacing: 4

        CaptionTextType {
            Layout.fillWidth: true
            text: root.label
            color: AmneziaStyle.color.textTertiary
            wrapMode: Text.Wrap
        }

        ButtonTextType {
            Layout.fillWidth: true
            text: root.text
            color: AmneziaStyle.color.textPrimary
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
    }
}
