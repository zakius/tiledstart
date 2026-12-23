// Modified by zakius for Tiled Start, 2026-12-12.
/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Layouts
import Qt.labs.qmlmodels
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

FocusScope {
    id: root

    clip: true

    activeFocusOnTab: true

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.margins: Kirigami.Units.largeSpacing

    signal addTile(metadata: variant)
    signal toggle
    // Arrow presses past the first or last row, for a view stacked with others.
    signal exitUp
    signal exitRight
    // Less than a screen of rows is left below, for a model that grows.
    signal nearEnd

    // The model that triggers items. Differs from model when model is a
    // DelegateModel that filters or reorders it.
    property var sourceModel: list.model
    property alias model: list.model
    // Read once here for all rows, see AppDelegate.
    readonly property color textColor: Kirigami.Theme.textColor
    readonly property real fontPointSize: Kirigami.Theme.defaultFont.pointSize
    // Storage id to icon file, from SearchView.
    property var iconFiles: ({})
    // Rows that take no focus, such as group headings: index => bool.
    property var skip: index => false
    ListView {
        id: list
        anchors.fill: parent
        focus: true

        Keys.onDownPressed: event => {
            const next = root.selectable(currentIndex + 1, 1)
            if (next >= 0)
                currentIndex = next
        }
        Keys.onRightPressed: root.exitRight()
        Keys.onLeftPressed: event => event.accepted = true
        Keys.onUpPressed: event => {
            const next = root.selectable(currentIndex - 1, -1)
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
        highlightResizeDuration: 0
        reuseItems: true
        // Deferred, so the model doesn't grow in the middle of a move.
        onContentYChanged: {
            if (contentY - originY + 2 * height > contentHeight)
                Qt.callLater(root.nearEnd)
        }
        delegate: AppDelegate{
            itemController: root
            onToggle: {
                root.toggle()
            }
        }
    }

    // One for the list, as one per row would be a third of each row's items.
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            const row = list.itemAt(mouse.x + list.contentX, mouse.y + list.contentY)
            if (!row || row.heading)
                return
            if (mouse.button === Qt.RightButton)
                root.showContextMenu(row)
            else
                row.trigger()
        }
        onPositionChanged: function(mouse) {
            const index = list.indexAt(mouse.x + list.contentX, mouse.y + list.contentY)
            if (index === list.currentIndex && list.activeFocus)
                return
            if (index >= 0 && !root.skip(index)) {
                list.currentIndex = index
                list.forceActiveFocus()
            }
        }
    }

    // Made on each right-click, not kept per list: idle, it only held memory.
    property SquareMenu openMenu: null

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

    // Reads sourceModel: the list's model can still be null when a tile launches.
    function runApp(url) {
        const model = root.sourceModel
        for (var i = 0; i < model.count; i++) {
            var modelIndex = model.index(i, 0)
            var favoriteId = model.data(modelIndex, Qt.UserRole + 3)
            if (favoriteId.startsWith("applications:")) favoriteId = favoriteId.replace("applications:", "")
            if (favoriteId == url) {
                model.trigger(i, "", null)
                return true
            }
        }
        return false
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
        list.currentIndex = selectable(0, 1)
        list.forceActiveFocus()
    }
}
