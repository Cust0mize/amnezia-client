import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "../Config"

Item {
    id: root

    property StackView stackView: StackView.view
    property bool focusOnActivation: true
    property Item initialFocusItem: root
    property bool isTabBarHidden: false

    Rectangle {
        anchors.fill: parent
        z: -1

        color: AmneziaStyle.color.bgBase
    }

    StackView.onActivated: {
        if (!root.focusOnActivation) {
            return
        }
        for (let item = root.Window.activeFocusItem; item; item = item.parent) {
            if (item === root.Overlay.overlay) {
                return
            }
        }
        if (SettingsController.isTvMode()) {
            if (!root.isTvNavigationFocused()) {
                root.focusFirstTvItem()
                Qt.callLater(function() {
                    if (!root.isTvNavigationFocused()) {
                        root.focusFirstTvItem()
                    }
                })
            }
            return
        }
        root.initialFocusItem.forceActiveFocus()
    }

    function isTvNavigationFocused() {
        for (let item = root.Window.activeFocusItem; item; item = item.parent) {
            if (item.objectName === "tvNavigationRail") {
                return true
            }
        }
        return false
    }

    function focusFirstTvItem() {
        let target = root.initialFocusItem
        if (target === root) {
            target = root.nextItemInFocusChain(true)
            let inside = false
            for (let item = target; item; item = item.parent) {
                if (item === root) {
                    inside = true
                    break
                }
            }
            if (!inside) {
                return
            }
        }
        if (target) {
            target.forceActiveFocus(Qt.TabFocusReason)
        }
    }
}
