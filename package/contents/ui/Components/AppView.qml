/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Qt.labs.qmlmodels
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
//import 'scripts/util.js' as Util

FocusScope {
    id: root

    property bool small: false
    clip: true

    activeFocusOnTab: true

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.margins: Kirigami.Units.largeSpacing

    signal addTile(metadata: variant)
    signal toggle
    // Arrow presses past the first or last row, for a view stacked with others.
    signal exitUp
    signal exitDown
    // Right in list mode, where a grid would move to the next item.
    signal exitRight

    // The model that triggers items. Differs from model when model is a
    // DelegateModel that filters or reorders it.
    property var sourceModel: list.model
    // Size to the items instead of scrolling, for a view inside a Flickable.
    property bool fitContent: false
    implicitHeight: fitContent ? list.contentHeight : 0

    property alias delegate: list.delegate
    property alias model: list.model
    property alias mouseActive: list.mouseActive
    // One item per row, for the app list beside the tiles.
    property bool listMode: false
    // Read once here for all rows, see AppDelegate.
    readonly property color textColor: Kirigami.Theme.textColor
    // Storage id to icon file, from SearchView.
    property var iconFiles: ({})
    // Rows that take no focus, such as group headings: index => bool.
    property var skip: index => false
    readonly property int itemWidth: listMode ? root.width : root.width / Math.round(root.width / (Kirigami.Units.gridUnit * 12))

    GridView {
        id: list
        anchors.fill: parent
        property bool mouseActive: true
        cellWidth: root.itemWidth
        cellHeight: Kirigami.Units.gridUnit * 2 + Kirigami.Units.largeSpacing * (root.listMode ? 2 : 4)
        clip: true
        focus: true
        interactive: !root.fitContent

        readonly property int columns: Math.max(1, Math.floor(width / cellWidth))
        Keys.onDownPressed: event => {
            const next = root.selectable(currentIndex + columns, columns)
            if (next < 0)
                root.exitDown()
            else
                currentIndex = next
        }
        Keys.onRightPressed: event => {
            if (root.listMode)
                root.exitRight()
            else
                event.accepted = false
        }
        Keys.onLeftPressed: event => {
            event.accepted = root.listMode
        }
        Keys.onUpPressed: event => {
            const next = root.selectable(currentIndex - columns, -columns)
            if (next < 0)
                root.exitUp()
            else
                currentIndex = next
        }

        highlight: Rectangle {
            visible: list.activeFocus
            color: Kirigami.Theme.highlightColor
            opacity: 0.7
        }
        highlightMoveDuration: 0
        reuseItems: true
        delegate: AppDelegate{
            itemController: root
            small: root.small
            itemWidth: root.itemWidth
            onToggle: {
                root.toggle()
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        propagateComposedEvents: true
        hoverEnabled: true
        onPositionChanged: function(mouse) {
            let pos = list.contentItem.mapFromItem(root, mouse.x, mouse.y)
            const index = list.indexAt(pos.x, pos.y)
            if (index >= 0 && !root.skip(index)) {
                list.currentIndex = index
                list.forceActiveFocus()
            }
        }
    }

    // Made on each right-click, not kept per list: idle, it only held memory.
    property PlasmaComponents.Menu openMenu: null

    Component {
        id: contextMenuComponent
        SquareMenu {
            id: contextMenu
            // The delegate the menu was opened on.
            property Item item: null

            SquareMenuItem{
                text: "Add to Tiles"
                icon.name: "emblem-favorite-symbolic"
                onClicked: {
                    var metadata = {
                        name: contextMenu.item.model.display,
                        // Settings pages have no icon name, only the file.
                        icon: contextMenu.item.decoration || contextMenu.item.model.iconFile || "",
                        useCustomBack: false,
                        useCustomFront: false,
                        backColor: Kirigami.Theme.backgroundColor.toString(),
                        frontColor: Kirigami.Theme.textColor.toString(),
                        // Settings pages from search carry a command instead.
                        actionType: contextMenu.item.model.command ? 1 : 0,
                        action: contextMenu.item.model.command || contextMenu.item.model.favoriteId.replace("applications:", "")
                    }
                    root.addTile(metadata);
                }
            }

            PlasmaComponents.MenuSeparator {}

            Repeater {
                model: {
                    const item = contextMenu.item
                    if (!item)
                        return null
                    if (root.sourceModel.actionsFor)
                        return root.sourceModel.actionsFor(item.sourceRow)
                    return item.model.hasActionList ? item.model.actionList : null
                }

                // Each entry is the menu item itself, not a Loader: the menu
                // sizes itself to its entries' widths, and a Loader it has
                // resized stops passing its entry's width on.
                delegate: DelegateChooser {
                    role: "type"
                    DelegateChoice {
                        roleValue: "separator"
                        PlasmaComponents.MenuSeparator {}
                    }
                    DelegateChoice {
                        SquareMenuItem {
                            required property var modelData
                            text: modelData.text
                            icon.name: modelData.icon
                            onTriggered: {
                                root.sourceModel.trigger(contextMenu.item.sourceRow, modelData.actionId, modelData.actionArgument);
                                contextMenu.close();
                            }
                        }
                    }
                }
            }
        }
    }

    function runApp(url) {
        for (var i = 0; i < root.model.count; i++) {
            var modelIndex = root.model.index(i, 0)
            var favoriteId = root.model.data(modelIndex, Qt.UserRole + 3)
            if (favoriteId.startsWith("applications:")) favoriteId = favoriteId.replace("applications:", "")
            if (favoriteId == url) {
                root.model.trigger(i, "", null)
                return
            }
        }
    }

    function showContextMenu(item: Item) {
        if (openMenu)
            openMenu.destroy()
        openMenu = contextMenuComponent.createObject(root, { item: item })
        openMenu.popup()
    }

    // The first row from index on, stepping by step, that takes focus; -1 if none.
    function selectable(index, step) {
        while (index >= 0 && index < list.count && root.skip(index))
            index += step
        return index >= 0 && index < list.count ? index : -1
    }

    function focusFirst() {
        list.currentIndex = Math.max(0, selectable(0, 1))
        list.forceActiveFocus()
    }

    function focusLast() {
        list.currentIndex = Math.max(0, selectable(list.count - 1, -1))
        list.forceActiveFocus()
    }
}
