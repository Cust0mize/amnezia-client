import QtQuick

Item {
    id: root

    visible: true
    opacity: 0
    enabled: false
    z: -1

    property var _pages: ({})
    property var _components: ({})
    property var _incubators: ({})
    property var _queue: []
    property bool _preloading: false
    property int _generation: 0

    onWidthChanged: _syncPageSizes()
    onHeightChanged: _syncPageSizes()

    function _syncPageSizes() {
        const keys = Object.keys(root._pages)
        for (let i = 0; i < keys.length; i++) {
            const page = root._pages[keys[i]]
            if (page && page.parent === root) {
                page.width = root.width
                page.height = root.height
            }
        }
    }

    function _pageProperties(pagePath) {
        return {
            "objectName": pagePath,
            "width": root.width,
            "height": root.height
        }
    }

    function getOrCreate(pagePath) {
        if (root._pages[pagePath]) {
            return root._pages[pagePath]
        }

        if (root._incubators[pagePath]) {
            const incubator = root._incubators[pagePath]
            incubator.forceCompletion()
            if (root._pages[pagePath]) {
                return root._pages[pagePath]
            }
            if (incubator.status === Component.Ready && incubator.object) {
                root._pages[pagePath] = incubator.object
                delete root._incubators[pagePath]
                delete root._components[pagePath]
                return root._pages[pagePath]
            }
            delete root._incubators[pagePath]
        }

        let comp = root._components[pagePath]
        if (!comp || comp.status !== Component.Ready) {
            comp = Qt.createComponent(pagePath, Component.PreferSynchronous)
        }

        if (comp.status === Component.Ready) {
            const obj = comp.createObject(root, root._pageProperties(pagePath))
            if (obj) {
                root._pages[pagePath] = obj
                delete root._components[pagePath]
                return obj
            }
        } else {
            console.warn("TabPageCache: failed to create", pagePath, comp.errorString())
        }

        return null
    }

    function startPreload(pagePaths) {
        let added = false
        for (let i = 0; i < pagePaths.length; i++) {
            const path = pagePaths[i]
            if (!path || root._pages[path] || root._incubators[path] || root._components[path] || root._queue.indexOf(path) !== -1) {
                continue
            }
            root._queue.push(path)
            added = true
        }
        if (added && !root._preloading && !preloadStartTimer.running && !nextStepTimer.running) {
            preloadStartTimer.restart()
        }
    }

    function clear() {
        root._generation++
        preloadStartTimer.stop()
        nextStepTimer.stop()
        root._queue = []
        root._preloading = false
        root._incubators = ({})
        root._components = ({})

        const keys = Object.keys(root._pages)
        for (let i = 0; i < keys.length; i++) {
            const page = root._pages[keys[i]]
            if (page) {
                page.destroy()
            }
        }
        root._pages = ({})
    }

    function _preloadNext() {
        if (root._preloading) {
            return
        }

        while (root._queue.length > 0) {
            const pagePath = root._queue.shift()
            if (root._pages[pagePath] || root._incubators[pagePath] || root._components[pagePath]) {
                continue
            }

            root._preloading = true
            const gen = root._generation
            const comp = Qt.createComponent(pagePath, Component.Asynchronous)
            root._components[pagePath] = comp

            if (comp.status === Component.Ready) {
                root._incubate(pagePath, comp, gen)
            } else if (comp.status === Component.Loading) {
                comp.statusChanged.connect(function() {
                    if (gen !== root._generation) {
                        return
                    }
                    if (comp.status === Component.Ready) {
                        root._incubate(pagePath, comp, gen)
                    } else if (comp.status === Component.Error) {
                        console.warn("TabPageCache: failed to load", pagePath, comp.errorString())
                        delete root._components[pagePath]
                        root._preloading = false
                        nextStepTimer.restart()
                    }
                })
            } else {
                console.warn("TabPageCache: failed to load", pagePath, comp.errorString())
                delete root._components[pagePath]
                root._preloading = false
                nextStepTimer.restart()
            }
            return
        }
    }

    function _incubate(pagePath, comp, gen) {
        if (gen !== root._generation) {
            return
        }

        if (root._pages[pagePath]) {
            delete root._components[pagePath]
            root._preloading = false
            nextStepTimer.restart()
            return
        }

        const incubator = comp.incubateObject(root, root._pageProperties(pagePath), Qt.Asynchronous)
        if (!incubator) {
            delete root._components[pagePath]
            root._preloading = false
            nextStepTimer.restart()
            return
        }

        if (incubator.status === Component.Ready) {
            if (incubator.object && !root._pages[pagePath]) {
                root._pages[pagePath] = incubator.object
            } else if (incubator.object) {
                incubator.object.destroy()
            }
            delete root._components[pagePath]
            root._preloading = false
            nextStepTimer.restart()
            return
        }

        if (incubator.status === Component.Loading) {
            root._incubators[pagePath] = incubator
            incubator.onStatusChanged = function(status) {
                if (status === Component.Ready) {
                    if (gen !== root._generation) {
                        if (incubator.object) {
                            incubator.object.destroy()
                        }
                        return
                    }
                    if (incubator.object && !root._pages[pagePath]) {
                        root._pages[pagePath] = incubator.object
                    } else if (incubator.object) {
                        incubator.object.destroy()
                    }
                    delete root._incubators[pagePath]
                    delete root._components[pagePath]
                    root._preloading = false
                    nextStepTimer.restart()
                } else if (status === Component.Error) {
                    console.warn("TabPageCache: failed to incubate", pagePath)
                    delete root._incubators[pagePath]
                    delete root._components[pagePath]
                    root._preloading = false
                    nextStepTimer.restart()
                }
            }
            return
        }

        delete root._components[pagePath]
        root._preloading = false
        nextStepTimer.restart()
    }

    Timer {
        id: preloadStartTimer

        interval: 50
        repeat: false
        onTriggered: root._preloadNext()
    }

    Timer {
        id: nextStepTimer

        interval: 16
        repeat: false
        onTriggered: root._preloadNext()
    }
}
