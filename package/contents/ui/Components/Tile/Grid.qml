// Modified by zakius for Tiled Start, 2026-12-12.
/*
 * SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Templates as T
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import ".." as Components
import org.kde.kirigami as Kirigami

import org.kde.plasma.plasma5support as Plasma5Support
import '../scripts/util.js' as Utils

pragma ComponentBehavior: Bound

Item {
    id: root
    anchors.fill: parent

    property int minRows: 0
    property int minColumns: 0
    readonly property real scrollX: scroll.contentX


    property ListModel itemModel: ListModel {
        onDataChanged: {
            refreshItems();
        }
        onCountChanged: {
            refreshItems();
        }
    }
    property var tiles: []
    property real cellSizeMultiplier: plasmoid.configuration.cellSize / 10
    readonly property real cellSize: Kirigami.Units.gridUnit * 2.5 * cellSizeMultiplier

    property bool dragMode: false
    property real paneWidth: 0
    // Icon name to icon file, from the search index, so tiles load icons off the main thread.
    property var iconPaths: ({})
    // The editor, the tile selector and the error dialog are made on first
    // use: until then they only held memory.
    property Editor sidebar: null
    // Made from their files on first use: naming their types here would
    // load QtQuick.Dialogs and kquickcontrolsaddons at startup.
    property var tileSelector: null
    property var errorDialog: null
    readonly property bool editMode: sidebar !== null && sidebar.visible
    property bool initialLoad: true

    signal showGrid()
    signal toggled()
    // Left pressed on a tile with no tile further left.
    signal exitLeft()
    signal expanded(view: variant , config: variant )

    Component.onCompleted: {
        getTiles()
    }

    Component {
        id: sidebarComponent
        Editor {
            anchors {
                top: parent.top
                left: parent.left
                bottom: parent.bottom
                margins: Kirigami.Units.largeSpacing
            }
            width: parent.width * 0.25 - Kirigami.Units.largeSpacing * 2

            onCloseClicked: root.closeEditor()
        }
    }

    // Tile view
    Item {
        id: gridContainer
        anchors.fill: parent

        // Edit mode background
        Rectangle {
            visible: root.editMode
            opacity: 0.3
            anchors.fill: gridContainer
            color: Kirigami.Theme.textColor
            z: -1
        }

        transformOrigin: Item.Right

        // Small beside the editor.
        scale: root.editMode ? 0.75 : 1
        Behavior on scale {
            ScaleAnimator { duration: 100 }
        }

        Loader {
            id: scrollBar
            active: scroll.contentHeight > scroll.height
            sourceComponent: ScrollBar {
                parent: scroll
            }
        }

        // A Flickable, not a ScrollView: the ScrollView's styled scroll bars
        // were built and laid out on the first open even with nothing to
        // scroll. The scroll bar comes only when the tiles overflow.
        Flickable {
            id: scroll
            anchors.fill: parent
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: grid.implicitWidth
            contentHeight: grid.implicitHeight
            ScrollBar.vertical: scrollBar.item
            ScrollBar.horizontal: horizontalBar.item

            Loader {
                id: horizontalBar
                active: scroll.contentWidth > scroll.width
                sourceComponent: ScrollBar { parent: scroll }
            }

            // The cells exist only as arithmetic. An item per cell, hundreds
            // of them in a GridLayout, took about 175 ms to build and lay out
            // on the first open.
            Item {
                id: grid
                readonly property int columns: Math.max(root.minColumns, Math.floor(scroll.width / root.cellSize))
                readonly property int rows: Math.floor(Math.max(scroll.height / root.cellSize, root.minRows))
                // The cell under a dragged tile, or -1. Numbers, not a { col, row }
                // object: a new object signals a change even for the same cell.
                property int currentColumn: -1
                property int currentRow: -1
                implicitWidth: columns * root.cellSize
                implicitHeight: rows * root.cellSize
                width: implicitWidth
                height: implicitHeight

                // The cell at a point in the grid, as { col, row }, or null outside it.
                function cellAt(x, y) {
                    const col = Math.floor(x / root.cellSize)
                    const row = Math.floor(y / root.cellSize)
                    if (x < 0 || y < 0 || col >= columns || row >= rows)
                        return null
                    return { col: col, row: row }
                }

                function setCurrent(cell) {
                    currentColumn = cell ? cell.col : -1
                    currentRow = cell ? cell.row : -1
                }

                // Cell outlines while a tile is dragged, the cell under it
                // highlighted. Made per drag: a Canvas keeps its grid-sized
                // image after it is hidden, tens of MB on a 4K screen. The
                // highlight is its own item because any repaint of the Canvas
                // redraws and uploads that whole image.
                Loader {
                    anchors.fill: parent
                    active: root.dragMode
                    sourceComponent: Canvas {
                        id: cells
                        // Applies to the highlight too, as its child.
                        opacity: 0.7
                        onAvailableChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.reset()
                            ctx.fillStyle = Kirigami.Theme.linkColor
                            const size = root.cellSize
                            for (let row = 0; row < grid.rows; row++) {
                                for (let col = 0; col < grid.columns; col++) {
                                    ctx.fillRect(col * size + 2, row * size + 2, size - 4, size - 4)
                                }
                            }
                        }
                        Connections {
                            target: grid
                            function onColumnsChanged() { cells.requestPaint() }
                            function onRowsChanged() { cells.requestPaint() }
                        }
                        Connections {
                            target: root
                            function onCellSizeChanged() { cells.requestPaint() }
                        }
                        Rectangle {
                            visible: grid.currentColumn >= 0
                            x: grid.currentColumn * root.cellSize + 2
                            y: grid.currentRow * root.cellSize + 2
                            width: root.cellSize - 4
                            height: width
                            color: Kirigami.Theme.highlightColor
                        }
                    }
                }
            }

            Item {
                id: tileBody
                anchors.fill:grid
                // Here, as handlers on the tiles would attach an object to
                // each. Beyond, the Flickable takes the arrows.
                function keyTile() {
                    let item = Window.activeFocusItem
                    while (item.parent !== tileBody)
                        item = item.parent
                    return item
                }
                Keys.onPressed: event => {
                    event.accepted = root.focusTileInDirection(keyTile(), event.key)
                    if (!event.accepted && event.key === Qt.Key_Left) {
                        root.exitLeft()
                        event.accepted = true
                    }
                }
                Keys.onReturnPressed: keyTile().activate({ button: Qt.LeftButton })
                Keys.onMenuPressed: {
                    const tile = keyTile()
                    tile.showContextMenu(tile.index)
                }
                Repeater {
                    id: tileRepeater
                    model: root.itemModel
                    delegate: Tile {
                        // Hide whole tiles under the app pane without moving the others.
                        visible: !root.paneWidth || model.column * root.cellSize - root.scrollX >= root.paneWidth
                    }
                }
            }

            // One focus highlight and one hover outline, drawn inside the tile
            // they are for: with its own pair, each tile held two more
            // rectangles and their theme objects.
            Rectangle {
                parent: root.focusedTile
                visible: root.focusedTile !== null && root.focusedTile.activeFocus
                anchors.fill: parent
                anchors.margins: Kirigami.Units.smallSpacing
                color: Kirigami.Theme.highlightColor
                opacity: 0.4
                z: 2
            }
            Rectangle {
                parent: root.hoveredTile
                visible: root.hoveredTile !== null && root.hoveredTile.hover
                anchors.fill: parent
                anchors.margins: Kirigami.Units.smallSpacing
                color: Qt.alpha(Kirigami.Theme.textColor, root.hoveredTile && root.hoveredTile.pressed ? 4 / 16 : 1 / 16)
                border.color: Qt.alpha(Kirigami.Theme.textColor, 8 / 16)
                border.width: 1
                z: 2
            }

            MouseArea {
                anchors.fill: parent
                propagateComposedEvents: true
                acceptedButtons: Qt.RightButton
                onClicked: function (mouse) {
                    var tile = tileBody.childAt(mouse.x, mouse.y)
                    var item = grid.cellAt(mouse.x, mouse.y)
                    if (tile && tile.model.plugin) {
                        mouse.accepted = false
                        return
                    }
                    if (item)
                        root.showCellMenu(item)
                }
            }

        }

    }

    // Context menus are made on each right-click: a menu kept per tile held
    // about 5 MB for eight tiles. A fresh one each time also because a menu
    // closed with Escape can stay visible to QML though gone from the
    // screen, and popup() on it then does nothing.
    property Components.SquareMenu contextMenu: null

    function showMenu(component: Component, properties) {
        if (contextMenu)
            contextMenu.destroy()
        contextMenu = component.createObject(root, properties)
        contextMenu.popup()
    }

    function showTileMenu(tile: Item, index: int) {
        showMenu(tileMenuComponent, { tile: tile, index: index })
    }

    function showCellMenu(cell) {
        showMenu(cellMenuComponent, { cell: cell })
    }

    Component {
        id: tileMenuComponent
        Components.SquareMenu {
            id: tileMenu
            property Item tile
            property int index
            Components.SquareMenuItem {
                text: i18n("Edit Tile")
                icon.name: "editor"
                onClicked: tileMenu.tile.openEditor()
            }
            Components.SquareMenuItem {
                text: i18n("Delete Tile")
                icon.name: "delete"
                onClicked: root.deleteTile(tileMenu.index)
            }
        }
    }

    Component {
        id: cellMenuComponent
        Components.SquareMenu {
            id: cellMenu
            property var cell
            Components.SquareMenuItem {
                text: i18n("Add Tile")
                icon.name: "application-x-executable"
                onClicked: {
                    root.showTileSelector(Qt.point(cellMenu.cell.col | 0, cellMenu.cell.row | 0))
                }
            }
        }
    }

    function showTileSelector(position: point) {
        if (!tileSelector) {
            tileSelector = Qt.createComponent("TileSelector.qml").createObject(root, {
                tiles: Qt.binding(() => root.tiles),
                controller: root,
            })
        }
        tileSelector.position = position
        tileSelector.open()
    }

    function showError(text: string) {
        if (!errorDialog)
            errorDialog = Qt.createComponent("ErrorDialog.qml").createObject(root)
        errorDialog.error = text
        errorDialog.open()
    }

    // Arrow keys move by tile geometry rather than grid cells, so tiles of
    // any size and position stay reachable.
    function focusTileInDirection(from, key) {
        const dir = { [Qt.Key_Left]: { x: -1, y: 0 }, [Qt.Key_Right]: { x: 1, y: 0 },
                      [Qt.Key_Up]: { x: 0, y: -1 }, [Qt.Key_Down]: { x: 0, y: 1 } }[key]
        if (!dir) return false
        const tiles = tileItems()
        const box = t => ({ x0: t.model.column, y0: t.model.row,
                            x1: t.model.column + t.model.tileWidth, y1: t.model.row + t.model.tileHeight })
        const next = tiles[Utils.nearestInDirection(tiles.map(box), box(from), dir)]
        if (!next) return false
        next.forceActiveFocus()
        return true
    }

    // The first arrow enters the grid from its top-left corner, moving the
    // way the arrow points (Left and Up as Right and Down): with tiles far
    // apart, the topmost tile can be the rightmost one.
    function focusFirstTile(key = Qt.Key_Right) {
        const tiles = tileItems()
        const box = t => ({ x0: t.model.column, y0: t.model.row,
                            x1: t.model.column + t.model.tileWidth, y1: t.model.row + t.model.tileHeight })
        const vertical = key === Qt.Key_Up || key === Qt.Key_Down
        const corner = vertical ? { x0: 0, y0: -1, x1: 1, y1: 0 } : { x0: -1, y0: 0, x1: 0, y1: 1 }
        const dir = vertical ? { x: 0, y: 1 } : { x: 1, y: 0 }
        const first = tiles[Utils.nearestInDirection(tiles.map(box), corner, dir)]
        if (!first) return false
        first.forceActiveFocus()
        return true
    }

    function tileItems() {
        return tileBody.children.filter(child => child.visible && child.hasOwnProperty("tileData"))
    }

    // Keep Qt's native Tab chain, including controls inside each tile.
    function insertionIndex(tile, end) {
        while (end > 0 && Utils.readingOrder(itemModel.get(end - 1), tile) > 0)
            end--
        return end
    }

    function finishMove() {
        for (let i = 1; i < itemModel.count; i++) {
            const to = insertionIndex(itemModel.get(i), i)
            if (to !== i)
                itemModel.move(i, to, 1)
        }
        updateGrid()
        refreshItems()
    }

    function updateGrid() {
        let rows = 0
        let columns = 0
        for (let i = 0; i < itemModel.count; i++) {
            const item = itemModel.get(i)
            columns = Math.max(columns, item.column + item.tileWidth)
            rows = Math.max(rows, item.row + item.tileHeight + 1)
        }
        minRows = rows
        minColumns = columns
    }

    property Item addedTile: null
    // The last tile that got the keyboard focus, and the mouse.
    property Tile focusedTile: null
    property Tile hoveredTile: null

    // The menu's content stays visible while its window is hidden (see
    // FullRepresentation). Installed tiles may pause on visible, as they could
    // in the upstream widgets, so their content goes in one of these.
    readonly property Component installedTileParent: Component {
        Item {
            anchors.fill: parent
            visible: Window.window !== null && Window.window.visible
        }
    }
    readonly property Component unavailableLabel: Component {
        PlasmaComponents.Label {
            required property string plugin
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing
            text: i18n("Unavailable: %1", plugin)
            wrapMode: Text.WrapAnywhere
            clip: true
            background: Rectangle { color: Kirigami.Theme.backgroundColor }
        }
    }

    // The picture behind a launcher tile's icon and name.
    readonly property Component backgroundImage: Component {
        Image {
            required property var tile
            anchors.fill: parent
            visible: tile.hasBackgroundImage
            asynchronous: true
            // An Image loads its source even while hidden.
            source: tile.hasBackgroundImage ? tile.metadata.backgroundImage : ""
            fillMode: [Image.Stretch, Image.PreserveAspectCrop, Image.PreserveAspectFit, Image.Pad][tile.metadata.imageMode]
        }
    }

    function revealTile(index) {
        root.showGrid()
        addedTile = tileRepeater.itemAt(index)
        if (!addedTile)
            return
        ensureVisible(addedTile)
    }

    function ensureVisible(tile) {
        const left = scroll.contentX + root.paneWidth
        if (tile.x < left || tile.width > scroll.width - root.paneWidth)
            scroll.contentX = Math.max(0, tile.x - root.paneWidth)
        else if (tile.x + tile.width > scroll.contentX + scroll.width)
            scroll.contentX = tile.x + tile.width - scroll.width
        if (tile.y < scroll.contentY || tile.height > scroll.height)
            scroll.contentY = tile.y
        else if (tile.y + tile.height > scroll.contentY + scroll.height)
            scroll.contentY = tile.y + tile.height - scroll.height
    }

    Rectangle {
        visible: root.addedTile !== null
        x: root.addedTile ? root.addedTile.x - scroll.contentX : 0
        y: root.addedTile ? root.addedTile.y - scroll.contentY : 0
        width: root.addedTile ? root.addedTile.width : 0
        height: root.addedTile ? root.addedTile.height : 0
        color: "transparent"
        border.width: 2
        border.color: Kirigami.Theme.highlightColor
    }

    function reportBlocked() {
        blockedTimer.restart()
    }

    Timer { id: blockedTimer; interval: 2500 }
    Loader {
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        active: blockedTimer.running
        sourceComponent: PlasmaComponents.Label {
            padding: Kirigami.Units.largeSpacing
            text: i18n("Another tile is in the way.")
            background: Rectangle { color: Kirigami.Theme.backgroundColor }
        }
    }

    property var deleted: []

    function deleteTile(index) {
        deleted.push(serializeTile(itemModel.get(index)))
        itemModel.remove(index)
        updateGrid()
        undoTimer.restart()
    }

    Timer {
        id: undoTimer
        interval: 6000
        onTriggered: root.deleted = []
    }

    Loader {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        active: undoTimer.running
        sourceComponent: Rectangle {
            color: Kirigami.Theme.backgroundColor
            border.color: Kirigami.Theme.highlightColor
            width: undoRow.implicitWidth + Kirigami.Units.largeSpacing * 2
            height: undoRow.implicitHeight + Kirigami.Units.largeSpacing
            RowLayout {
                id: undoRow
                anchors.centerIn: parent
                PlasmaComponents.Label { text: i18n("Tile deleted") }
                // Plain like ToolBar's button: Plasma's Button parsed its SVG
                // theme frame on the first deletion, most of its cost.
                T.AbstractButton {
                    id: undoButton
                    text: i18n("Undo")
                    hoverEnabled: true
                    activeFocusOnTab: true
                    padding: Kirigami.Units.smallSpacing * 2
                    implicitWidth: implicitContentWidth + leftPadding + rightPadding
                    implicitHeight: implicitContentHeight + topPadding + bottomPadding
                    Keys.onReturnPressed: clicked()
                    Keys.onEnterPressed: clicked()
                    background: Rectangle {
                        color: Qt.alpha(Kirigami.Theme.highlightColor, undoButton.down ? 0.3 : undoButton.hovered ? 0.15 : 0)
                        border.width: 1
                        border.color: undoButton.hovered || undoButton.visualFocus ? Kirigami.Theme.highlightColor
                            : Qt.alpha(Kirigami.Theme.textColor, 0.3)
                    }
                    contentItem: PlasmaComponents.Label { text: undoButton.text }
                    onClicked: {
                        const tile = root.deleted.pop()
                        root.addTile(tile.plugin, tile.metadata, tile.tileWidth, tile.tileHeight, tile.column, tile.row)
                        if (root.deleted.length)
                            undoTimer.restart()
                        else
                            undoTimer.stop()
                    }
                }
            }
        }
    }

    function serializeTile(item) {
        return {
            metadata: JSON.parse(item.metadata),
            plugin: item.plugin,
            tileWidth: item.tileWidth,
            tileHeight: item.tileHeight,
            column: item.column,
            row: item.row,
        }
    }

    function serializeModel() {
        const list = []
        for (let i = 0; i < itemModel.count; i++)
            list.push(serializeTile(itemModel.get(i)))
        return list
    }

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        onNewData: function(source, data) {
            disconnectSource(source)
            if (source !== root.tilesCommand)
                return
            if (data.stderr) {
                root.showError(data.stderr)
                return
            }
            root.parseTileData(data.stdout)
        }
    }

    // Runs a tile's command.
    function run(command) {
        executable.connectSource(command)
    }

    // The colors Kirigami finds in an icon, { background, foreground } by icon
    // name. Each icon is read once, however many tiles show it, and its
    // ImageColors is dropped then, as it holds the icon and its color clusters.
    property var iconColors: ({})
    // Kept in the configuration, as reading them takes about as long per icon
    // as opening the menu. They hold for as long as the search index's digest
    // and the text color, which symbolic icons take, stay the same.
    property string iconsDigest
    readonly property string iconsKey: iconsDigest && iconsDigest + Kirigami.Theme.textColor
    property var savedColors: JSON.parse(plasmoid.configuration.iconColors)

    function readIconColors(icon) {
        if (icon in iconColors)
            return
        iconColors[icon] = savedColors.colors[icon]
        if (iconColors[icon])
            Qt.callLater(iconColorsChanged)
        else
            colorReader.createObject(root, { icon: icon })
    }

    onIconsKeyChanged: {
        if (savedColors.key && savedColors.key !== iconsKey)
            for (const icon in iconColors)
                colorReader.createObject(root, { icon: icon })
        savedColors.key = iconsKey
        saveIconColors()
    }

    function saveIconColors() {
        if (iconsKey)
            plasmoid.configuration.iconColors = JSON.stringify({ key: iconsKey, colors: iconColors })
    }

    Component {
        id: colorReader
        Kirigami.ImageColors {
            required property string icon
            // Set once, not bound: an ImageColors crashes when its source
            // changes while it still loads an image file.
            Component.onCompleted: source = icon
            onPaletteChanged: {
                // As text: a color value reads this object again on each use.
                root.iconColors[icon] = { background: String(background), foreground: String(foreground) }
                // One signal for the icons read in one go.
                Qt.callLater(root.iconColorsChanged)
                Qt.callLater(root.saveIconColors)
                destroy()
            }
        }
    }

    // Without a position, the tile goes to the first spot where it overlaps
    // no other tile, scanning rows top to bottom.
    function addTile(type, metadata, len = 2, breadth = 2, col = -1, row = -1) {
        len = Math.max(1, len)
        breadth = Math.max(1, breadth)
        const spot = freeSpot(len, breadth, col, row)
        const index = insertionIndex(spot, itemModel.count)
        itemModel.insert(index, {
            grid: grid, controller: root, metadata: JSON.stringify(metadata), plugin: type,
            tileWidth: len, tileHeight: breadth, column: spot.column, row: spot.row,
        })
        updateGrid()
        revealTile(index)
    }

    // A tile that opens an app or settings page of the app list or search.
    function addLauncher(app, icon, col, row) {
        addTile("icon", {
            name: app.display,
            // Settings pages have no icon name, only the file.
            icon: icon || app.iconFile || "",
            backColor: Kirigami.Theme.backgroundColor.toString(),
            frontColor: Kirigami.Theme.textColor.toString(),
            // Settings pages carry a command instead.
            actionType: app.command ? 1 : 0,
            action: app.command || app.favoriteId.replace("applications:", ""),
        }, 2, 2, col, row)
    }

    function freeSpot(len, breadth, preferredCol, preferredRow) {
        const columns = Math.max(len, grid.columns)
        if (preferredCol >= 0 && preferredCol + len <= columns && preferredRow >= 0 &&
                Utils.fits(itemModel, preferredCol, preferredRow, len, breadth))
            return { column: preferredCol, row: preferredRow }
        return Utils.firstFreeSpot(itemModel, len, breadth, columns)
    }

    function createTile(tile, col = 0, row = 0) {
        addTile(tile.plugin, tile.defaults, tile.preferredWidth, tile.preferredHeight, col, row)
    }

    readonly property string tilesCommand: "python3 -B " + Utils.localArgument(Qt.resolvedUrl("../scripts/tileLoader.py"))
        + " " + Utils.localArgument(Qt.resolvedUrl("./builtin/"))

    function getTiles() {
        executable.connectSource(tilesCommand)
    }

    function parseTileData(data) {
        let tiles = JSON.parse(data)
        for (const tile of tiles)
            if (tile.error) console.warn(tile.error)
        root.tiles = tiles.filter((o) => !o.hasOwnProperty("error"))
        root.loadTiles()
    }

    function loadTiles() {
        saveTiles()
        initialLoad = true
        itemModel.clear()

        var items = JSON.parse(plasmoid.configuration.tiles);
        items.sort(Utils.readingOrder)

        items.forEach((item) => {
            itemModel.append({ grid: grid, controller: root, metadata: JSON.stringify(item.metadata), plugin: item.plugin, tileWidth: item.tileWidth, tileHeight: item.tileHeight, column: item.column, row: item.row });
        });
        root.updateGrid()
        initialLoad = false
    }

    property bool savePending: false

    // One edit can change many tiles and properties: they share one save.
    function refreshItems() {
        if (initialLoad || savePending)
            return
        savePending = true
        Qt.callLater(saveTiles)
    }

    function saveTiles() {
        if (!savePending)
            return
        savePending = false
        plasmoid.configuration.tiles = JSON.stringify(serializeModel())
    }

    function openEditor(widget = null, data = {}) {
        root.showGrid()
        if (!sidebar)
            sidebar = sidebarComponent.createObject(root)
        if (sidebar.currentPage)
            sidebar.currentPage.destroy();
        // Shown first: a page made while hidden computes its theme colors
        // again when it shows.
        sidebar.visible = true;
        if (widget)
            sidebar.currentPage = widget.createObject(sidebar.content, data);
    }

    function closeEditor() {
        if (!sidebar)
            return
        if (sidebar.currentPage)
            sidebar.currentPage.destroy();
        sidebar.visible = false;
    }

}
