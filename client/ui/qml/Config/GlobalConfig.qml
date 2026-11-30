pragma Singleton
import QtQuick

Item {
    readonly property string screenHome: "qrc:/ScreenHome.qml"
    readonly property string screenHomeIntroGifEx1: "qrc:/ScreenHomeIntroGifEx1.qml"

    readonly property int screenWidth: 380
    readonly property int screenHeight: 680

    readonly property int defaultMargin: 20

    function isMobile() {
        if (Qt.platform.os === "android" ||
                Qt.platform.os === "ios") {
            return true
        }
        return false
    }

    function isDesktop() {
        if (Qt.platform.os === "windows" ||
                Qt.platform.os === "linux" ||
                Qt.platform.os === "osx") {
            return true
        }
        return false
    }

    TextEdit{
        id: clipboard
        visible: false
    }

    function focusInitialItem(container) {
        const items = []
        collectFocusableItems(container, items)
        const target = items.find(item => item.checked === true) || items[0]
        if (target) {
            target.forceActiveFocus(Qt.TabFocusReason)
        }
    }

    function collectFocusableItems(item, out) {
        if (!item || !item.visible) {
            return
        }
        if (item.activeFocusOnTab && item.enabled) {
            out.push(item)
        }
        for (let i = 0; i < item.children.length; ++i) {
            collectFocusableItems(item.children[i], out)
        }
    }

    function copyToClipBoard(text) {
        if (SettingsController.isTvMode()) {
            PageController.showQrCode(text)
            return
        }
        clipboard.text = text
        clipboard.selectAll()
        clipboard.copy()
        clipboard.select(0, 0)
    }
}
