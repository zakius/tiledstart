/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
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
    property Timer activationTimer: Timer {
        interval: 250
        running: false

    }

    backgroundColor: "transparent"

    onVisibleChanged: {
        if (visible) {
            searchField.text = ""
            mainItem.forceActiveFocus()
        } else {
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

    // Until the search list has rows, each frame offers it some to build.
    property Connections buildAhead: Connections {
        target: root
        enabled: searchView.shown.length === 0
        function onFrameSwapped() { searchView.buildAhead() }
    }

    onSearchingChanged: {
        // Keys go to the shown list, never to the hidden one.
        if (root.searching)
            searchView.forceActiveFocus()
        else if (searchView.activeFocus)
            mainItem.forceActiveFocus()
        tileView.closeEditor()
        if (expandedView.currentView)
            expandedView.currentView.destroy()
    }

    // The All Apps button: shows or hides the app list, and remembers it.
    function setAppListShown(shown) {
        plasmoid.configuration.showAppList = shown
        if (shown)
            appsView.focusFirst()
    }

    function reloadData() {
    }

    // DashboardWindow.toggle() always opens full screen, over the panels. A
    // maximized frameless window gets the screen minus always-visible panels.
    function toggleWindow() {
        if (root.visible) {
            root.close()
        } else if (plasmoid.configuration.keepPanelVisible) {
            root.showMaximized()
            root.requestActivate()
        } else {
            root.showFullScreen()
            root.requestActivate()
        }
    }

    function toggleMode() {
        if (root.visible) {
            if (activationTimer.running && !root.searching) {
                root.setAppListShown(true);
                return;
            }
            activationTimer.stop();
        } else {
            activationTimer.start();
        }
        root.toggleWindow();
    }

    Component.onCompleted: {
        rootModel.refresh();
        kicker.reset.connect(reloadData);
    }


    mainItem: Item {
        id: mainItem
        anchors.fill: parent
        focus: true

        Keys.onReleased: event => {
            if (event.key === Qt.Key_Escape) {
                root.close()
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
                if (root.activeFocusItem === mainItem)
                    event.accepted = tileView.focusFirstTile(event.key)
            }
        }

        Item{
            id: background
            anchors.fill: parent
            opacity: plasmoid.configuration.backgroundOpacity / 100
            z: 0
            // Made only when used: even hidden, the image loaded and the blur
            // rendered offscreen on the first open.
            Loader {
                anchors.fill: parent
                active: plasmoid.configuration.useBackgroundImage
                sourceComponent: Item {
                    Image {
                        id: bgImage
                        anchors.fill: parent
                        source: plasmoid.configuration.backgroundImage
                        opacity: 0
                        fillMode: Image.PreserveAspectCrop
                    }
                    MultiEffect {
                        source: bgImage
                        anchors.fill: bgImage
                        anchors.margins: -64
                        blurEnabled: true
                        blurMax: 64
                        blur: plasmoid.configuration.backgroundImageBlur / 100
                    }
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
            sourceComponent: Tutorial.Guide{}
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
                onToggleAppList: root.setAppListShown(!plasmoid.configuration.showAppList)
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // App list and search results, on the left as in the Windows 10
                // start menu. With the list hidden, search shows it over the
                // tiles instead of beside them: moving the tiles aside would lay
                // them all out again on the first and last letter, and make
                // them jump while typing.
                Item {
                    id: appPane
                    // Hidden by opacity, so its lists stay laid out and their rows
                    // exist before they are shown, and moved off screen so the
                    // mouse reaches the tiles. Not disabled: switching enabled
                    // restyles every label inside, a 6 ms layout pass per switch.
                    readonly property bool shown: plasmoid.configuration.showAppList || root.searching
                    opacity: shown ? 1 : 0
                    transform: Translate { x: appPane.shown ? 0 : -2 * appPane.width }
                    width: Kirigami.Units.gridUnit * 16
                    height: parent.height
                    z: 1

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -Kirigami.Units.largeSpacing
                        visible: !plasmoid.configuration.showAppList
                        color: Kirigami.Theme.backgroundColor
                    }

                    ColumnLayout {
                        id: appColumn
                        anchors.fill: parent

                        PlasmaComponents.TextField {
                            id: searchField
                            Layout.fillWidth: true
                            placeholderText: i18n("Search...")
                            // Square, to line up with the result rows below.
                            leftPadding: Kirigami.Units.largeSpacing
                            rightPadding: Kirigami.Units.largeSpacing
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
                                listMode: true
                                anchors.fill: parent
                                model: rootModel.count ? rootModel.modelForRow(0) : null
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
                                listMode: true
                                anchors.fill: parent
                                appsModel: appsView.model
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

                RowLayout {
                    anchors.fill: parent
                    spacing: Kirigami.Units.largeSpacing * 2

                    // Keeps the shown app list's place.
                    Item {
                        visible: plasmoid.configuration.showAppList
                        Layout.preferredWidth: appPane.width
                        Layout.fillHeight: true
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Tile.Grid {
                            id: tileView
                            anchors.fill: parent
                            property variant appsView: appsView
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
                                radius: Kirigami.Units.mediumSpacing
                            }
                        }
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
