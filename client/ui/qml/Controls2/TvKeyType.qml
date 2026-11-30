import QtQuick
import QtQuick.Controls

import Style 1.0

import "TextTypes"

AbstractButton {
    id: root

    property bool primary: false
    property bool secondary: false

    implicitHeight: 40
    implicitWidth: 40

    focusPolicy: Qt.TabFocus
    hoverEnabled: true

    Keys.onEnterPressed: root.click()
    Keys.onReturnPressed: root.click()

    background: Rectangle {
        radius: 8
        color: root.primary ? (root.visualFocus ? AmneziaStyle.color.textPrimary : AmneziaStyle.color.bgAction)
                            : (root.visualFocus || root.hovered ? AmneziaStyle.color.bgPanel : AmneziaStyle.color.bgSheet)

        FocusRingType {
            radius: 8
            visible: root.visualFocus
        }
    }

    contentItem: ButtonTextType {
        text: root.text
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: root.primary ? AmneziaStyle.color.textInverted
                            : root.secondary ? AmneziaStyle.color.textTertiary : AmneziaStyle.color.textPrimary
    }
}
