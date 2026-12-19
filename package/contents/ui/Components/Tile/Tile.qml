// Modified by zakius for Tiled Start, 2026-12-12.
/*
 * SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import '../scripts/util.js' as Utils

Item {
    id: root

    required property var model
    required property int index
    property var controller: model.controller
    property var grid: model.grid
    property bool toggleOnActivate: true

    property variant config: null
    property variant tileData: ({})
    property QtObject internalTile: null

    Loader {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        active: root.unavailable
        sourceComponent: PlasmaComponents.Label {
            text: i18n("Unavailable: %1", root.model.plugin)
            wrapMode: Text.WrapAnywhere
            clip: true
            background: Rectangle { color: Kirigami.Theme.backgroundColor }
        }
    }
    property bool unavailable: false

    property alias hover: mouseArea.containsMouse

    width: model.tileWidth * controller.cellSize
    height: model.tileHeight * controller.cellSize
    x: model.column * controller.cellSize
    y: model.row * controller.cellSize

    z: 1000

    activeFocusOnTab: true
    onActiveFocusChanged: if (activeFocus) controller.ensureVisible(root)

    Component.onCompleted: {
        let tileInfo = controller.tiles.find((tile) => tile.plugin == root.model.plugin)
        if (!tileInfo) {
            unavailable = true
            return
        }
        root.config = new Utils.TileData(root, tileInfo.defaults)

        // For backward compatibility with API 0.9
        root.tileData = JSON.parse(root.model.metadata)

        const builtin = tileInfo.path.startsWith(Qt.resolvedUrl("builtin/").toString().replace("file://", ""))
        const tileContent = Qt.createComponent(tileInfo.path + "/" +tileInfo.main)
        if (tileContent.status == Component.Ready) {
            var intTile = tileContent.createObject(builtin ? root : installedTileParent, {
                metadata: Qt.binding(function() { return root.config }),
                                                   container: root
            } );
            internalTile = intTile
            unavailable = !intTile
        } else {
            unavailable = true
            console.error("Error loading tile", root.model.plugin , " :", tileContent.errorString());
        }

    }

    // Sync changes from old API to new one
    onTileDataChanged: {
        sync()
    }

    function sync () {
        // tileData changes once while the tile is created, before
        // Component.onCompleted made the config: writing it to the model
        // then would replace the saved metadata with {}.
        if (!root.tileData || !root.config) return

        root.model.metadata = JSON.stringify(root.tileData)
        let tileInfo = controller.tiles.find((tile) => tile.plugin == root.model.plugin)
        root.config = new Utils.TileData(root, tileInfo.defaults)
        // root.configChanged()
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        drag.target: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        hoverEnabled: true


        onClicked: function (mouse) {
            // If we are in the same place, acctivate the tile
            if (mouse.button != Qt.RightButton) {
                if (root.controller.editMode){
                    root.openEditor();
                    return
                }
                if (root.internalTile?.activate) {
                    const activated = root.internalTile.activate(mouse)
                    if (activated !== false && root.toggleOnActivate)
                        controller.toggled()
                }
                return;
            }
            if (mouse.button == Qt.RightButton) {
                root.showContextMenu(root.index);
                mouse.accepted = true;
            }
        }

        onReleased: function(mouse) {
            root.grid.current = null
            const cell = root.grid.cellAt(root.x, root.y)
            if (cell && (cell.col !== root.model.column || cell.row !== root.model.row)) {
                if (Utils.moveTiles(controller.itemModel, root.index, root.tileData.grouping, cell.col, cell.row))
                    controller.updateGrid()
            }
            snapToGrid()
        }

        function snapToGrid() {
            root.x = Qt.binding(() => root.model.column * controller.cellSize)
            root.y = Qt.binding(() => root.model.row * controller.cellSize)
        }

        onCanceled: snapToGrid()

        drag.onActiveChanged:  {
            if (mouseArea.drag.active)
                root.controller.dragMode = true
                else {
                    root.controller.dragMode = false
                }
        }

        onMouseXChanged: function(mouse) { mouseArea.move(mouse) }
        onMouseYChanged: function(mouse) { mouseArea.move(mouse) }

        function move(mouse) {
            var loc = root.grid.mapFromItem(root.controller.tileContainer, root.x, root.y)
            root.grid.current = root.grid.cellAt(loc.x, loc.y)
        }
    }

    // Arrow presses don't reach the grid past its ScrollView.
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            const tiles = controller.tileItems().sort((a, b) => Utils.readingOrder(a.model, b.model))
            const step = event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) ? -1 : 1
            let next = tiles[tiles.indexOf(root) + step]
            // The Qt focus chain still follows creation order after a drag.
            if (!next) {
                next = root.nextItemInFocusChain(step > 0)
                while (next !== root && tiles.includes(next))
                    next = next.nextItemInFocusChain(step > 0)
            }
            if (next)
                next.forceActiveFocus()
            event.accepted = !!next
            return
        }
        event.accepted = controller.focusTileInDirection(root, event.key)
        if (!event.accepted && event.key === Qt.Key_Left) {
            controller.exitLeft()
            event.accepted = true
        }
    }

    Keys.onReturnPressed: {
        if (root.controller.editMode){
            root.openEditor();
            return
        }
        if (root.internalTile?.activate) {
            const activated = root.internalTile.activate({
                button: Qt.LeftButton
            })
            if (activated !== false && root.toggleOnActivate)
                controller.toggled()
        }
    }

    Keys.onMenuPressed: root.showContextMenu(root.index);

    //Keyboard focus indicator
    Rectangle {
        visible: root.activeFocus
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing

        color: Kirigami.Theme.highlightColor
        opacity: 0.4
        z: 2
    }

    HoverOutlineEffect {
        anchors.fill: parent
        mouseArea: mouseArea
        anchors.margins: Kirigami.Units.smallSpacing
        z: 2
    }

    // The menu's content stays visible while its window is hidden (see
    // FullRepresentation). Installed tiles may pause on visible, as they could
    // in the upstream widgets, so their content goes here.
    Item {
        id: installedTileParent
        anchors.fill: parent
        visible: root.Window.window !== null && root.Window.window.visible
    }


    function showContextMenu(index: int) {
        root.controller.showTileMenu(root, index)
    }


    function openEditor() {
        if (unavailable) {
            controller.showError(i18n("Reinstall %1 or delete this tile.", model.plugin))
            return
        }
        const tileInfo = controller.tiles.find((tile) => tile.plugin == root.model.plugin)
        var conf = Qt.createComponent(tileInfo.path + "/" + tileInfo.config);
        if (conf.status === Component.Ready) {
            const tileOpts = {
                tile: root,
                config: Qt.binding(function() {
                    return root.config
                })
            }
            root.controller.openEditor(conf, tileOpts);
        } else {
            console.log("Error loading tile editor FOR", root.model.plugin , " :", conf.errorString());
        }
    }

    function expandView() {
        const tileInfo = controller.tiles.find((tile) => tile.plugin == root.model.plugin)
        if (!tileInfo.expandedView) return
            var expansion = Qt.createComponent(tileInfo.path + "/" + tileInfo.expandedView);
        if (expansion.status === Component.Ready) {
            const tileOpts = {
                tile: root,
                config: Qt.binding(function() {
                    return root.config
                })
            }
            root.controller.expanded(expansion, tileOpts);
        } else {
            console.log("Error loading expanded view FOR", root.model.plugin , " :", expansion.errorString());
        }
    }
}
