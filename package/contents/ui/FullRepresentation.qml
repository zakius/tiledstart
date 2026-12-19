// Modified by zakius for Tiled Start, 2026-12-12.
/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.private.kicker as Kicker

import './Components'
import './Components/Tile' as Tile
import './Components/Tutorial' as Tutorial

Kicker.DashboardWindow {
    id: root

    readonly property bool searching: searchField.text != ""
    // Icons for CompactRepresentation to shrink, see scripts/searchIndex.py.
    readonly property var iconsToShrink: searchView.extras.shrink || []
    // Whether the All Apps list shows. Each open starts from the setting.
    property bool appListShown: plasmoid.configuration.showAppList
    // The blurred background image, "" for none.
    property url backgroundFile: ""

    backgroundColor: "transparent"

    onVisibleChanged: {
        if (visible) {
            searchField.text = ""
            appListShown = plasmoid.configuration.showAppList
            menuContent.forceActiveFocus()
        } else {
            tileView.addedTile = null
            searchView.preloadIcons = false
        }
        tileView.closeEditor()
    }

    // The app icons load once the menu shows its first frame, well before
    // a search needs them, and stay off the first frame's work.
    property Connections iconLoad: Connections {
        target: root
        enabled: root.visible && !searchView.preloadIcons
        function onFrameSwapped() { searchView.preloadIcons = true }
    }

    // The hidden All apps list gets its rows after the menu's first frame,
    // where building them took a quarter of the first open.
    property bool appsReady: false
    property Connections appsLoad: Connections {
        target: root
        enabled: !root.appsReady
        function onFrameSwapped() { root.appsReady = true }
    }

    // Until the search list has rows, each frame offers it some to build.
    property Connections buildAhead: Connections {
        target: root
        enabled: !root.searching && searchView.shown.length === 0
        function onFrameSwapped() { searchView.buildAhead() }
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

    function reloadData() {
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
        kicker.reset.connect(reloadData);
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
            // The image comes blurred from BackgroundCache, scaled down: it is
            // only drawn here, so opening the menu does no blur work.
            Loader {
                anchors.fill: parent
                active: root.backgroundFile != ""
                sourceComponent: Image {
                    source: root.backgroundFile
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Kirigami.Theme.backgroundColor
            opacity: plasmoid.configuration.overlayOpacity / 100
        }

        Loader {
            anchors.fill: parent
            visible: plasmoid.configuration.firstRun
            active: plasmoid.configuration.firstRun
            sourceComponent: Tutorial.Guide { launcher: appsView }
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
                            PlasmaComponents.ToolButton {
                                id: clearSearch
                                anchors.right: parent.right
                                height: parent.height
                                width: height
                                visible: root.searching
                                text: "×"
                                font.pixelSize: Kirigami.Units.gridUnit
                                Accessible.name: i18n("Clear search")
                                focusPolicy: Qt.NoFocus
                                onClicked: searchField.clear()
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
                                iconFiles: searchView.iconFiles
                                onAddTile: metadata => tileView.addTile("icon", metadata)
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
                                onAddTile: metadata => tileView.addTile("icon", metadata)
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
                        color: Kirigami.Theme.backgroundColor
                    }
                }
            }

            SessionBar {
                Layout.alignment: Qt.AlignLeft | Qt.AlignBottom
                iconPaths: searchView.iconPaths
                onToggle: root.toggleWindow()
            }
        }
    }
}
