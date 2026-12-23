// Modified by zakius for Tiled Start, 2026-12-12.
/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.private.kicker as Kicker

import './Components'
import './Components/Tile' as Tile

Kicker.DashboardWindow {
    id: root

    readonly property bool searching: searchField.text != ""
    // Icons for CompactRepresentation to shrink, see scripts/searchIndex.py.
    readonly property var iconsToShrink: searchView.iconsToShrink
    function iconShrunk(file, small, saved) { searchView.iconShrunk(file, small, saved) }
    // Whether the All Apps list shows. Each open starts from the setting.
    property bool appListShown: plasmoid.configuration.showAppList
    // The background image and the size to load it at, see BackgroundCache.
    property url backgroundFile: ""
    property var backgroundSourceSize: undefined

    backgroundColor: "transparent"

    onVisibleChanged: {
        if (visible) {
            searchField.text = ""
            appListShown = plasmoid.configuration.showAppList
            menuContent.forceActiveFocus()
        } else {
            tileView.addedTile = null
            // Hidden with the window it would keep working, as the network
            // list does scanning and measuring traffic.
            if (expandedView.currentView)
                expandedView.currentView.destroy()
        }
        tileView.closeEditor()
    }

    // What the first open leaves for after its first frame, one step per
    // frame, as together they overran one: rows for the hidden search list,
    // rows for the hidden All apps list, then the app icons. A search without
    // matches empties its list, which then gets rows again.
    property bool appsReady: false
    readonly property bool searchNeedsRows: !searching && searchView.shown.length === 0 && searchView.apps.length > 0
    property Connections afterFrame: Connections {
        target: root
        enabled: root.searchNeedsRows || !root.appsReady || !searchView.preloadIcons
        function onFrameSwapped() {
            if (root.searchNeedsRows)
                searchView.buildAhead()
            else if (!root.appsReady)
                root.appsReady = true
            else
                searchView.preloadIcons = true
            // The next step waits for a frame, so ask for one.
            root.update()
        }
    }

    onSearchingChanged: {
        // Keys go to the shown list, never to the hidden one.
        if (root.searching)
            searchView.forceActiveFocus()
        else if (searchView.activeFocus || (searchField.activeFocus && !root.appListShown))
            menuContent.forceActiveFocus()
        tileView.closeEditor()
        if (expandedView.currentView)
            expandedView.currentView.destroy()
    }

    function setAppListShown(shown) {
        tileView.closeEditor()
        appListShown = shown
        if (root.searching)
            searchView.focusResults()
        else if (shown)
            appsView.focusFirst()
        else
            menuContent.forceActiveFocus()
    }

    // DashboardWindow.toggle() always opens full screen, over the panels. A
    // maximized frameless window gets the screen minus always-visible panels.
    // Closing hides, and Escape does too: close() (and toggle()) destroys the
    // platform window, and the next open waited for the render thread to
    // build its swapchain and EGL surface again.
    function toggleWindow() {
        if (root.visible) {
            root.hide()
        } else if (plasmoid.configuration.keepPanelVisible) {
            root.showMaximized()
            root.requestActivate()
        } else {
            root.showFullScreen()
            root.requestActivate()
        }
    }

    // RootModel refreshes itself on completion in main.qml.
    Component.onCompleted: {
        if (plasmoid.configuration.firstRun)
            plasmoid.configuration.showAppList = false
    }

    // In data, not DashboardWindow's mainItem: the window hides its mainItem
    // on every close and shows it on every open, and showing it recomputed
    // the theme colors of every item in the menu, 40% of each open.
    data: Item {
        id: menuContent
        anchors.fill: parent
        focus: true

        HoverHandler {
            // Closing a popup sends hover events even if the pointer is still.
            enabled: tileView.addedTile !== null
            property point origin: Qt.point(-1, -1)
            onEnabledChanged: origin = Qt.point(-1, -1)
            onPointChanged: {
                if (origin.x < 0)
                    origin = point.position
                else if (origin.x !== point.position.x || origin.y !== point.position.y)
                    tileView.addedTile = null
            }
        }
        Keys.onShortcutOverride: event => {
            tileView.addedTile = null
            event.accepted = false
        }

        Keys.onReleased: event => {
            if (event.key === Qt.Key_Escape) {
                event.accepted = true
                if (root.searching)
                    searchField.clear()
                else
                    root.hide()
            }
        }

        // Keys a focused tile, the app list or the search results don't use
        // propagate here.
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Backspace) {
                searchField.text = searchField.text.substr(0, searchField.text.length - 1)
                event.accepted = true
            } else if (/^[^\x00-\x1f\x7f]+$/.test(event.text)) {
                // printable text only, so Tab, Esc and Backspace keep their meaning
                searchField.text += event.text
                event.accepted = true
            } else if (event.key === Qt.Key_Left && appPane.shown) {
                // past the leftmost tile: into the list
                (root.searching ? searchView : appsView).forceActiveFocus()
                event.accepted = true
            } else if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].includes(event.key)) {
                // In a freshly opened menu the first arrow puts the cursor on
                // the top-left tile.
                if (root.activeFocusItem === menuContent)
                    event.accepted = tileView.focusFirstTile(event.key)
            }
        }

        Item{
            id: background
            anchors.fill: parent
            opacity: plasmoid.configuration.backgroundOpacity / 100
            z: 0
            // A blurred image comes ready-made from BackgroundCache, scaled
            // down: it is only drawn here, so opening the menu does no blur work.
            Loader {
                anchors.fill: parent
                active: root.backgroundFile != ""
                sourceComponent: Image {
                    source: root.backgroundFile
                    sourceSize: root.backgroundSourceSize
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: menuContent.Kirigami.Theme.backgroundColor
            opacity: plasmoid.configuration.overlayOpacity / 100
        }

        Loader {
            anchors.fill: parent
            visible: plasmoid.configuration.firstRun
            active: plasmoid.configuration.firstRun
            // Not by its type, which would load it at every start.
            onActiveChanged: if (active) setSource("Components/Guide.qml", { launcher: appsView })
            Component.onCompleted: activeChanged()
        }

        ColumnLayout{
            id: container
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing * 2
            visible: !plasmoid.configuration.firstRun
            spacing: Kirigami.Units.largeSpacing

            ToolBar {
                id: toolBar
                Layout.fillWidth: true
                iconPaths: searchView.iconPaths
                appListShown: root.appListShown
                onToggleAppList: root.setAppListShown(!root.appListShown)
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // Both lists overlay the same grid so tiles stay put.
                Item {
                    id: appPane
                    // Hidden by opacity, so its lists stay laid out and their rows
                    // exist before they are shown, and moved off screen so the
                    // mouse reaches the tiles. Not disabled: switching enabled
                    // restyles every label inside, a 6 ms layout pass per switch.
                    readonly property bool shown: root.appListShown || root.searching
                    opacity: shown ? 1 : 0
                    transform: Translate { x: appPane.shown ? 0 : -2 * appPane.width }
                    width: Kirigami.Units.gridUnit * 16
                    height: parent.height
                    z: 1

                    ColumnLayout {
                        id: appColumn
                        anchors.fill: parent

                        PlasmaComponents.TextField {
                            id: searchField
                            Layout.fillWidth: true
                            placeholderText: i18n("Search...")
                            // Square, to line up with the result rows below.
                            leftPadding: Kirigami.Units.largeSpacing
                            rightPadding: clearSearch.visible ? clearSearch.width : Kirigami.Units.largeSpacing
                            // Plain like ToolBar's button: Plasma's ToolButton
                            // parsed its SVG theme frame on the first letter.
                            T.AbstractButton {
                                id: clearSearch
                                anchors.right: parent.right
                                height: parent.height
                                width: height
                                visible: root.searching
                                text: "×"
                                Accessible.name: i18n("Clear search")
                                focusPolicy: Qt.NoFocus
                                hoverEnabled: true
                                onClicked: searchField.clear()
                                background: Rectangle {
                                    color: clearSearch.down ? Qt.alpha(menuContent.Kirigami.Theme.highlightColor, 0.3)
                                        : clearSearch.hovered ? Qt.alpha(menuContent.Kirigami.Theme.highlightColor, 0.15) : "transparent"
                                    border.width: clearSearch.hovered ? 1 : 0
                                    border.color: menuContent.Kirigami.Theme.highlightColor
                                }
                                contentItem: Text {
                                    text: clearSearch.text
                                    textFormat: Text.PlainText
                                    color: searchField.color
                                    font.pixelSize: Kirigami.Units.gridUnit
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                            background: Rectangle {
                                implicitHeight: Kirigami.Units.gridUnit * 2
                                Kirigami.Theme.colorSet: Kirigami.Theme.View
                                Kirigami.Theme.inherit: false
                                color: Kirigami.Theme.backgroundColor
                                border.width: 1
                                border.color: searchField.activeFocus ? Kirigami.Theme.highlightColor
                                    : Qt.alpha(Kirigami.Theme.textColor, 0.3)
                            }
                            Keys.onDownPressed: (root.searching ? searchView : appsView).forceActiveFocus()
                        }

                        // The search list stays laid out under the app list, for
                        // the same reason.
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            AppView {
                                id: appsView
                                visible: !root.searching
                                anchors.fill: parent
                                model: root.appListShown || root.appsReady ? searchView.appsModel : null
                                sourceModel: searchView.appsModel
                                apps: searchView.apps
                                onAddTile: (app, icon) => tileView.addLauncher(app, icon)
                                onToggle: root.toggleWindow()
                                onExitUp: searchField.forceActiveFocus()
                                onExitRight: tileView.focusFirstTile()
                            }

                            SearchView {
                                id: searchView
                                // Hidden like appPane, for the same reasons.
                                opacity: root.searching ? 1 : 0
                                transform: Translate { x: root.searching ? 0 : -2 * searchView.width }
                                anchors.fill: parent
                                appsModel: rootModel.count ? rootModel.modelForRow(0) : null
                                query: searchField.text
                                showSettings: plasmoid.configuration.searchSettings
                                onAddTile: (app, icon) => tileView.addLauncher(app, icon)
                                onToggle: root.toggleWindow()
                                onExitUp: searchField.forceActiveFocus()
                                onExitRight: tileView.focusFirstTile()
                            }
                        }
                    }
                }

                Tile.Grid {
                    id: tileView
                    paneWidth: appPane.shown ? appPane.width : 0
                    onShowGrid: {
                        searchField.clear()
                        root.setAppListShown(false)
                    }
                    anchors.fill: parent
                    property variant appsView: appsView
                    // What the Add Tile dialog offers as programs and settings pages.
                    property var pickableApps: searchView.apps
                    property var pickableSettings: searchView.settings
                    iconPaths: searchView.iconPaths
                    iconsDigest: searchView.digest

                    onToggled: root.toggleWindow()
                    onExitLeft: {
                        if (appPane.shown)
                            (root.searching ? searchView : appsView).forceActiveFocus()
                    }

                    onExpanded: function (view, data) {
                        if (expandedView.currentView)
                            expandedView.currentView.destroy()
                        expandedView.currentView = view.createObject(expandedView, data)
                    }
                }

                Item {
                    id: expandedView
                    anchors.centerIn: parent

                    property Item currentView: null
                    visible: currentView

                    width: parent.width / 2
                    height: parent.height / 2

                    Rectangle {
                        anchors.fill: parent
                        color: menuContent.Kirigami.Theme.backgroundColor
                    }
                }
            }

            SessionBar {
                Layout.alignment: Qt.AlignLeft | Qt.AlignBottom
                iconPaths: searchView.iconPaths
                onToggle: root.toggleWindow()
                onOpenAccountSettings: tileView.run("systemsettings kcm_users")
            }
        }
    }
}
