import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "../Components"

PageType {
    id: root

    property bool isControlsDisabled: false
    property bool isTabBarDisabled: false
    property bool isTabBarShown: true
    readonly property bool isTvMode: SettingsController.isTvMode()
    readonly property real tabBarHeight: tabBar.visible ? tabBar.height : 0

    Connections {
        target: PageController

        function onGoToPageHome() {
            if (PageController.isStartPageVisible()) {
                root.isTabBarShown = false
                tabBarStackView.clear(StackView.Immediate)
                tabPageCache.clear()
                var startPagePath = PageController.getPagePath(PageEnum.PageSetupWizardStart)
                tabBarStackView.push(startPagePath, { "objectName" : startPagePath }, StackView.Immediate)
            } else {
                root.isTabBarShown = true
                tabBar.setCurrentIndex(0)
                tvNavigationRail.currentIndex = TvNavigationRail.Section.Home
                tabBarStackView.goToTabBarPage(root.isTvMode ? PageEnum.PageTvHome : PageEnum.PageHome)
                root.preloadTabPages()
            }
        }

        function onGoToPageSettings() {
            tabBar.setCurrentIndex(2)
            tvNavigationRail.currentIndex = TvNavigationRail.Section.Settings
            tabBarStackView.goToTabBarPage(PageEnum.PageSettings)
        }

        function onGoToPageViewConfig() {
            var pagePath = PageController.getPagePath(PageEnum.PageSetupWizardViewConfig)
            tabBarStackView.push(pagePath, { "objectName" : pagePath }, StackView.PushTransition)
        }

        function onGoToShareConnectionPage(headerText, configContentHeaderText, configCaption, configExtension, configFileName) {
            var pagePath = PageController.getPagePath(PageEnum.PageShareConnection)
            tabBarStackView.push(pagePath,
                                 { "objectName" : pagePath,
                                     "headerText" : headerText,
                                     "configContentHeaderText" : configContentHeaderText,
                                     "configCaption" : configCaption,
                                     "configExtension" : configExtension,
                                     "configFileName" : configFileName
                                 },
                                 StackView.PushTransition)
        }

        function onDisableControls(disabled) {
            isControlsDisabled = disabled
        }

        function onDisableTabBar(disabled) {
            isTabBarDisabled = disabled
        }

        function onClosePage() {
            if (tabBarStackView.depth <= 1) {
                PageController.hideWindow()
                return
            }
            tabBarStackView.pop()
        }

        function onGoToPage(page, slide, pageProperties) {
            var pagePath = PageController.getPagePath(page)
            var properties = Object.assign({ "objectName" : pagePath }, pageProperties)

            if (slide) {
                tabBarStackView.push(pagePath, properties, StackView.PushTransition)
            } else {
                tabBarStackView.push(pagePath, properties, StackView.Immediate)
            }
        }

        function onGoToStartPage() {
            while (tabBarStackView.depth > 1) {
                tabBarStackView.pop()
            }
        }

        function onEscapePressed() {
            if (root.isControlsDisabled || root.isTabBarDisabled) {
                return
            }

            if (root.isTvMode) {
                if (tvNavigationRail.focusInside) {
                    root.focusTvContent()
                } else if (tabBarStackView.depth <= 1
                           && tabBarStackView.currentItem.objectName !== PageController.getPagePath(PageEnum.PageTvHome)) {
                    PageController.goToPageHome()
                } else {
                    PageController.closePage()
                }
                return
            }

            var pageName = tabBarStackView.currentItem.objectName
            if ((pageName === PageController.getPagePath(PageEnum.PageShare)) ||
                    (pageName === PageController.getPagePath(PageEnum.PageSettings)) ||
                    (pageName === PageController.getPagePath(PageEnum.PageSetupWizardConfigSource))) {
                PageController.goToPageHome()
            } else {
                PageController.closePage()
            }
        }
    }

    Connections {
        target: ConnectionController

        function onNoInstalledContainers() {
            PageController.setTriggeredByConnectButton(true)

            ServersUiController.setProcessedServerId(ServersUiController.defaultServerId)
            PageController.goToPage(PageEnum.PageSetupWizardEasy)
        }
    }

    Connections {
        target: InstallController

        function onInstallationErrorOccurred(error) {
            PageController.showBusyIndicator(false)

            PageController.showErrorMessage(error)

            var needCloseCurrentPage = false
            var currentPageName = tabBarStackView.currentItem.objectName

            if (currentPageName === PageController.getPagePath(PageEnum.PageSetupWizardInstalling)) {
                needCloseCurrentPage = true
            } else if (currentPageName === PageController.getPagePath(PageEnum.PageDeinstalling)) {
                needCloseCurrentPage = true
            }
            if (needCloseCurrentPage) {
                PageController.closePage()
            }
        }

        function onWrongInstallationUser(message) {
            onInstallationErrorOccurred(message)
        }

        function onUpdateContainerFinished(message, closePage) {
            PageController.showNotificationMessage(message)
            if (closePage) {
                PageController.closePage()
            }
        }

        function onCachedProfileCleared(message) {
            PageController.showNotificationMessage(message)
        }

        function onRemoveServerFinished(finishedMessage) {
            if (!ServersUiController.getServersCount()) {
                PageController.goToPageHome()
            } else {
                PageController.goToStartPage()
                PageController.goToPage(PageEnum.PageSettingsServersList)
            }
            PageController.showNotificationMessage(finishedMessage)
        }

        function onRemoveAllContainersFinished(finishedMessage) {
            if (tabBarStackView.currentItem.objectName === PageController.getPagePath(PageEnum.PageDeinstalling)) {
                PageController.closePage()
            }
            PageController.showNotificationMessage(finishedMessage)
        }

        function onRemoveContainerFinished(finishedMessage) {
            if (tabBarStackView.currentItem.objectName === PageController.getPagePath(PageEnum.PageDeinstalling)) {
                PageController.closePage()
            }
            PageController.closePage()
            PageController.showNotificationMessage(finishedMessage)
        }
    }

    Connections {
        target: ImportController

        function onImportErrorOccurred(error, goToPageHome) {
            PageController.showErrorMessage(error)
        }

        function onRestoreAppConfig(data) {
            PageController.showBusyIndicator(true)
            SettingsController.restoreAppConfigFromData(data)
            PageController.showBusyIndicator(false)
        }
    }

    Connections {
        target: SettingsController

        function onLoggingDisableByWatcher() {
            PageController.showNotificationMessage(qsTr("Logging was disabled after 14 days, log files were deleted"))
        }

        function onRestoreBackupFinished() {
            PageController.showNotificationMessage(qsTr("Settings restored from backup file"))
            PageController.goToPageHome()
        }

        function onLoggingStateChanged() {
            if (SettingsController.isLoggingEnabled) {
                var message = qsTr("Logging is enabled. Note that logs will be automatically" +
                                   "disabled after 14 days, and all log files will be deleted.")
                PageController.showNotificationMessage(message)
            }
        }
    }

    Connections {
        target: SubscriptionUiController

        function onErrorOccurred(error) {
            PageController.showErrorMessage(error)
        }
    }

    Connections {
        target: SubscriptionUiController

        function onApiConfigRemoved(message) {
            PageController.showNotificationMessage(message)
        }

        function onApiServerRemoved(message) {
            if (!ServersUiController.getServersCount()) {
                PageController.goToPageHome()
            } else {
                PageController.goToStartPage()
                PageController.goToPage(PageEnum.PageSettingsServersList)
            }
            PageController.showNotificationMessage(message)
        }

        function onInstallServerFromApiFinished(message, preferredDefaultIndex) {
            PageController.goToPageHome()
            PageController.showNotificationMessage(message)
        }

        function onBackgroundPurchaseCompleted(message) {
            if (!root.isTabBarShown) {
                PageController.goToPageHome()
            }
            PageController.showNotificationMessage(message)
        }

        function onChangeApiCountryFinished(message) {
            PageController.goToPageHome()
            PageController.showNotificationMessage(message)
        }

        function onReloadServerFromApiFinished(message) {
            PageController.goToPageHome()
            PageController.showNotificationMessage(message)
        }
    }

    function preloadTabPages() {
        if (!root.isTabBarShown) {
            return
        }
        const pages = root.isTvMode
            ? [
                PageEnum.PageSettingsServersList,
                PageEnum.PageTvSplitTunneling,
                PageEnum.PageSetupWizardConfigSource,
                PageEnum.PageSettings
            ]
            : [
                PageEnum.PageSettings,
                PageEnum.PageSetupWizardConfigSource
            ]
        if ((root.isTvMode && tvNavigationRail.shareVisible)
                || (!root.isTvMode && shareTabButton.visible)) {
            pages.push(PageEnum.PageShare)
        }
        tabPageCache.startPreload(pages.map(function(page) {
            return PageController.getPagePath(page)
        }))
    }

    function openTvSection(section) {
        switch (section) {
        case TvNavigationRail.Section.Home:
            tabBarStackView.goToTabBarPage(PageEnum.PageTvHome)
            ServersUiController.setProcessedServerId(ServersUiController.defaultServerId)
            break
        case TvNavigationRail.Section.Servers:
            tabBarStackView.goToTabBarPage(PageEnum.PageSettingsServersList)
            break
        case TvNavigationRail.Section.SplitTunneling:
            tabBarStackView.goToTabBarPage(PageEnum.PageTvSplitTunneling)
            break
        case TvNavigationRail.Section.AddConnection:
            tabBarStackView.goToTabBarPage(PageEnum.PageSetupWizardConfigSource)
            break
        case TvNavigationRail.Section.Share:
            tabBarStackView.goToTabBarPage(PageEnum.PageShare)
            break
        case TvNavigationRail.Section.Settings:
            tabBarStackView.goToTabBarPage(PageEnum.PageSettings)
            break
        }
    }

    function focusTvContent() {
        const page = tabBarStackView.currentItem
        const item = tvNavigationRail.returnItem
        for (let it = item; it; it = it.parent) {
            if (it === page) {
                if (item.visible && item.enabled) {
                    item.forceActiveFocus(Qt.TabFocusReason)
                    return
                }
                break
            }
        }
        if (page && page.focusFirstTvItem) {
            page.focusFirstTvItem()
        }
    }

    TvNavigationRail {
        id: tvNavigationRail

        anchors.top: parent.top
        anchors.bottom: tvHintsBar.top
        anchors.left: parent.left

        visible: root.isTvMode
                 && root.isTabBarShown
                 && !(tabBarStackView.currentItem && tabBarStackView.currentItem.isTabBarHidden === true)
        width: visible ? implicitWidth : 0
        enabled: !root.isControlsDisabled && !root.isTabBarDisabled
        shareVisible: root.isTvMode && ServersUiController.hasServerWithWriteAccess()

        onSectionRequested: function(section) {
            root.openTvSection(section)
        }

        onContentRequested: root.focusTvContent()

        Connections {
            target: ServersModel

            function onModelReset() {
                tvNavigationRail.shareVisible = root.isTvMode && ServersUiController.hasServerWithWriteAccess()
                if (tvNavigationRail.shareVisible) {
                    root.preloadTabPages()
                }
            }
        }
    }

    TvQrCodeDialog {
        id: tvQrCodeDialog
    }

    Connections {
        target: PageController

        function onQrCodeRequested(text) {
            tvQrCodeDialog.showText(text)
        }
    }

    TvHintsBar {
        id: tvHintsBar

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        visible: root.isTvMode
        height: visible ? implicitHeight : 0
        navigationFocused: tvNavigationRail.focusInside
        navigationAvailable: tvNavigationRail.visible
    }

    TabPageCache {
        id: tabPageCache

        anchors.fill: tabBarStackView
    }

    StackViewType {
        id: tabBarStackView

        anchors.top: parent.top
        anchors.right: parent.right
        anchors.left: tvNavigationRail.visible ? tvNavigationRail.right : parent.left
        anchors.bottom: root.isTvMode ? tvHintsBar.top : tabBar.top

        enabled: !root.isControlsDisabled

        function goToTabBarPage(page) {
            var pagePath = PageController.getPagePath(page)
            var cachedPage = tabPageCache.getOrCreate(pagePath)
            if (cachedPage) {
                if (tabBarStackView.depth === 1 && tabBarStackView.currentItem === cachedPage) {
                    return
                }
                if (tabBarStackView.depth > 1 && tabBarStackView.get(0) === cachedPage) {
                    tabBarStackView.pop(null, StackView.Immediate)
                    return
                }
                tabBarStackView.clear(StackView.Immediate)
                tabBarStackView.push(cachedPage, StackView.Immediate)
                return
            }
            tabBarStackView.clear(StackView.Immediate)
            tabBarStackView.replace(pagePath, { "objectName" : pagePath }, StackView.Immediate)
        }

        Component.onCompleted: {
            if (PageController.isStartPageVisible()) {
                root.isTabBarShown = false
                var startPagePath = PageController.getPagePath(PageEnum.PageSetupWizardStart)
                tabBarStackView.push(startPagePath, { "objectName" : startPagePath })
            } else {
                root.isTabBarShown = true
                var homePage = root.isTvMode ? PageEnum.PageTvHome : PageEnum.PageHome
                var homePagePath = PageController.getPagePath(homePage)
                ServersUiController.setProcessedServerId(ServersUiController.defaultServerId)
                var cachedHome = tabPageCache.getOrCreate(homePagePath)
                if (cachedHome) {
                    tabBarStackView.push(cachedHome, StackView.Immediate)
                } else {
                    tabBarStackView.push(homePagePath, { "objectName" : homePagePath })
                }
                root.preloadTabPages()
            }
        }
    }

    TabBarType {
        id: tabBar

        anchors.right: parent.right
        anchors.left: parent.left
        anchors.bottom: parent.bottom

        visible: !root.isTvMode
                 && root.isTabBarShown
                 && tabBarStackView.depth <= 1
                 && !(tabBarStackView.currentItem && tabBarStackView.currentItem.isTabBarHidden === true)

        // Also adjust TabBar position when keyboard appears (Android 14+ workaround)
        anchors.bottomMargin: PageController.imeHeight

        height: visible ? implicitHeight : 0

        enabled: !root.isControlsDisabled && !root.isTabBarDisabled

        TabBarButtonType {
            id: homeTabButton

            text: qsTr("Home")
            icon.source: "qrc:/images/controls/home.svg"

            onClicked: {
                tabBarStackView.goToTabBarPage(PageEnum.PageHome)
                ServersUiController.setProcessedServerId(ServersUiController.defaultServerId)
            }
        }

        TabBarButtonType {
            id: shareTabButton

            Connections {
                target: ServersModel

                function onModelReset() {
                    if (!SettingsController.isOnTv()) {
                        var hasServerWithWriteAccess = ServersUiController.hasServerWithWriteAccess()
                        shareTabButton.visible = hasServerWithWriteAccess
                        if (hasServerWithWriteAccess) {
                            root.preloadTabPages()
                        }
                    }
                }
            }

            visible: !SettingsController.isOnTv() && ServersUiController.hasServerWithWriteAccess()

            text: qsTr("Share")
            icon.source: "qrc:/images/controls/share-2.svg"

            onClicked: {
                tabBarStackView.goToTabBarPage(PageEnum.PageShare)
            }
        }

        TabBarButtonType {
            id: settingsTabButton

            text: qsTr("Settings")
            icon.source: "qrc:/images/controls/settings.svg"
            showBadge: ServersUiController.hasServersFromGatewayApi && NewsModel.hasUnread && SettingsController.isNewsNotificationsEnabled()

            onClicked: {
                tabBarStackView.goToTabBarPage(PageEnum.PageSettings)
            }
        }

        TabBarButtonType {
            id: plusTabButton

            text: qsTr("Add")
            icon.source: "qrc:/images/controls/plus.svg"

            onClicked: {
                tabBarStackView.goToTabBarPage(PageEnum.PageSetupWizardConfigSource)
            }
        }
    }
}
