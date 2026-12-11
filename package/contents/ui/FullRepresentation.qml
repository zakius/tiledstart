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
    property Timer activationTimer: Timer {
        interval: 250
        running: false

    }

    backgroundColor: "transparent"

    onVisibleChanged: {
        if (visible) {
            searchField.text = ""
            mainItem.forceActiveFocus()
        }
        tileView.closeEditor()
    }

    onSearchingChanged: {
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
            if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].includes(event.key)) {
                if (!root.searching)
                    tileView.handleKeys(event);
                else
                    return;
            }
        }

        Keys.onPressed: function (button) {
            const pressedKey = button.key;
            if (pressedKey == Qt.Key_Backspace) {
                searchField.text = searchField.text.substr(0, searchField.text.length - 1)
                return;
            }
            if ((pressedKey >= Qt.Key_A && pressedKey <= Qt.Key_Z) || (pressedKey >= Qt.Key_0 && pressedKey <= Qt.Key_9) || button.text == " ") {
                searchField.text += button.text
                return;
            }
        }

        Item{
            id: background
            anchors.fill: parent
            opacity: plasmoid.configuration.backgroundOpacity / 100
            z: 0
            Image {
                id: bgImage
                anchors.fill: parent;
                visible: plasmoid.configuration.useBackgroundImage
                source: plasmoid.configuration.backgroundImage
                opacity: 0
                fillMode: Image.PreserveAspectCrop
            }
            MultiEffect {
                visible: plasmoid.configuration.useBackgroundImage
                source: bgImage
                anchors.fill: bgImage
                anchors.margins: -64
                blurEnabled: true
                // saturation: 10
                // contrast: 0.2
                blurMax: 64
                blur: plasmoid.configuration.backgroundImageBlur / 100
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
                onToggle: root.toggleWindow()
                onToggleAppList: root.setAppListShown(!plasmoid.configuration.showAppList)
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Kirigami.Units.largeSpacing * 2

                // App list and search results, on the left as in the
                // Windows 10 start menu. Search shows it even while hidden.
                ColumnLayout {
                    id: appColumn
                    visible: plasmoid.configuration.showAppList || root.searching
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 16
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 16
                    Layout.fillWidth: false
                    Layout.fillHeight: true

                    PlasmaComponents.TextField {
                        id: searchField
                        Layout.fillWidth: true
                        placeholderText: i18n("Search...")
                        onTextChanged: {
                            runnerModel.query = text
                            if (text != "")
                                searchView.forceActiveFocus()
                        }
                        Keys.onDownPressed: (root.searching ? searchView : appsView).forceActiveFocus()
                    }

                    AppView {
                        id: appsView
                        visible: !root.searching
                        listMode: true
                        Layout.margins: 0
                        model: rootModel.count ? rootModel.modelForRow(0) : null
                        onAddTile: metadata => tileView.addTile("icon", metadata)
                        onToggle: root.toggleWindow()
                        onExitUp: searchField.forceActiveFocus()
                    }

                    SearchView {
                        id: searchView
                        visible: root.searching
                        listMode: true
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        // Forces the function be re-run every time runnerModel.count changes.
                        // This is absolutely necessary to make the search view work reliably.'
                        // (From Kickoff source code)
                        model: runnerModel.count ? runnerModel.modelForRow(0) : null
                        query: runnerModel.query
                        onAddTile: metadata => tileView.addTile("icon", metadata)
                        onToggle: root.toggleWindow()
                        onExitUp: searchField.forceActiveFocus()
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Tile.Grid {
                        id: tileView
                        anchors.fill: parent
                        property variant appsView: appsView

                        onToggled: root.toggleWindow()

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

            SessionBar {
                Layout.alignment: Qt.AlignLeft | Qt.AlignBottom
                onToggle: root.toggleWindow()
            }
        }
    }
}
