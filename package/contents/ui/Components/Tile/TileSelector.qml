// Modified by zakius for Tiled Start, 2026-12-12.
/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */
import QtCore
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import QtQuick.Controls as QQC2

import QtQuick.Dialogs
import org.kde.plasma.plasma5support as Plasma5Support
import ".." as Components
import "../scripts/match.js" as Match
import "../scripts/util.js" as Utils

pragma ComponentBehavior: Bound

Kirigami.Dialog {
    id: root
    // Square, as everything in the menu that isn't round.
    Component.onCompleted: background.radius = 0
    title: picking === "apps" ? i18n("Program") : picking === "settings" ? i18n("Settings page") : i18n("Add Tile")

    required property var tiles
    required property var controller
    property point position: Qt.point(0, 0)

    property var installer: Plasma5Support.DataSource {
        engine: "executable"
        onNewData: function(source, data) {
            disconnectSource(source)
            if (data.stderr) {
                root.controller.showError(data.stderr)
                return
            }
            if (!data.stdout)
                root.controller.getTiles()
            root.statusDialog.createObject(root, { text: data.stdout || "Successfully installed" }).open()
        }
    }

    // These and the filter row were a quarter of the first open.
    readonly property Component statusDialog: Kirigami.Dialog {
        Component.onCompleted: background.radius = 0
        onClosed: destroy()
        padding: Kirigami.Units.largeSpacing
        property alias text: label.text
        PlasmaComponents.Label {
            id: label
        }
    }

    property var fileDialog: null
    readonly property Component fileDialogComponent: FileDialog {
        currentFolder: StandardPaths.standardLocations(StandardPaths.DownloadLocation)[0]
        nameFilters: ["Tile zip archive (*.tile.zip)"]
        onAccepted: {
            const script = Utils.localArgument(Qt.resolvedUrl("../scripts/tileInstaller.py"))
            root.installer.connectSource("python3 -B " + script + " " + Utils.localArgument(selectedFile))
        }
    }

    customFooterActions: [
        Kirigami.Action {
            text: i18n("Download Tiles...")
            icon.name: "download"
            onTriggered: {
                Qt.openUrlExternally("https://kavinunethsara.github.io/tiledwidgets/store")
            }
        },
        Kirigami.Action {
            text: i18n("Install from file")
            icon.name: "install"
            onTriggered: {
                if (!root.fileDialog)
                    root.fileDialog = root.fileDialogComponent.createObject(root)
                root.fileDialog.open()
            }
        }
    ]

    // "" lists the tile types; "apps" and "settings" list the programs or
    // settings pages a launcher tile can open, with a filter.
    property string picking: ""
    onClosed: picking = ""
    onPickingChanged: {
        listView.currentIndex = 0
        if (picking !== "") {
            filterRow.active = true
            filterRow.item.filter.forceActiveFocus()
        } else
            filterRow.item.filter.text = ""
    }

    // Tile types, or rows of SearchView's lists.
    readonly property var entries: {
        if (picking === "")
            return [
                { kind: "apps", name: i18n("Program"), description: i18n("A tile that opens an app"), icon: "application-x-executable" },
                { kind: "settings", name: i18n("Settings page"), description: i18n("A tile that opens a System Settings page"), icon: "preferences-system" },
                ...root.tiles.slice().sort((a, b) => a.name.localeCompare(b.name))
            ]
        const query = Match.fold(filterRow.item?.filter.text)
        const source = (picking === "apps" ? root.controller.pickableApps : root.controller.pickableSettings) || []
        return source.filter(entry => entry.name.includes(query) || entry.english.includes(query))
    }

    function choose(index) {
        const chosen = entries[index]
        if (!chosen)
            return
        if (chosen.kind) {
            root.picking = chosen.kind
            return
        }
        const { x, y } = root.position
        if (chosen.plugin)
            root.controller.createTile(chosen, x, y)
        else
            root.controller.addLauncher(chosen, typeof chosen.decoration === "string" ? chosen.decoration : "", x, y)
        root.close()
    }

    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing

        Loader {
            id: filterRow
            active: false
            visible: root.picking !== ""
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing
            sourceComponent: RowLayout {
                property alias filter: filter
                QQC2.Button {
                    icon.name: "go-previous"
                    text: i18n("Back")
                    display: QQC2.AbstractButton.IconOnly
                    onClicked: root.picking = ""
                }
                Kirigami.SearchField {
                    id: filter
                    Layout.fillWidth: true
                    // Picks only on Enter, not while typing.
                    autoAccept: false
                    onTextChanged: listView.currentIndex = 0
                    Keys.onDownPressed: listView.incrementCurrentIndex()
                    Keys.onUpPressed: listView.decrementCurrentIndex()
                    onAccepted: root.choose(listView.currentIndex)
                }
            }
        }

        ListView {
            id: listView
            Layout.fillWidth: true
            implicitWidth: Math.min(440, root.parent.width - 4 * Kirigami.Units.gridUnit)
            implicitHeight: Math.min(Kirigami.Units.gridUnit * 30, root.parent.height * 0.65)
            clip: true
            focus: root.picking === ""
            keyNavigationEnabled: true
            boundsBehavior: Flickable.StopAtBounds
            // Rows draw their own highlight, so it never trails the mouse.
            highlightFollowsCurrentItem: false

            // Only what a row shows, as the view copies the model.
            model: root.entries.map(entry => ({
                name: entry.display || entry.name,
                description: entry.description || "",
                icon: entry.decoration || entry.icon,
                iconFile: entry.iconFile || root.controller.iconPaths[entry.icon] || ""
            }))
            Keys.onReturnPressed: root.choose(currentIndex)
            Keys.onEnterPressed: root.choose(currentIndex)

            // Read once here: in a row, each would attach a theme object to it.
            readonly property color textColor: Kirigami.Theme.textColor
            readonly property color highlightColor: Qt.alpha(Kirigami.Theme.highlightColor, 0.3)
            readonly property font nameFont: Qt.font(Object.assign({}, Kirigami.Theme.defaultFont, { weight: Font.DemiBold }))
            readonly property font descriptionFont: Kirigami.Theme.smallFont

            // Placed by hand and with plain Text, as in the app list: with
            // layouts and labels the rows took most of the time to open.
            delegate: MouseArea {
                id: del
                required property var modelData
                required property int index
                readonly property real textHeight: name.implicitHeight + (description.visible ? description.implicitHeight : 0)
                width: ListView.view.width
                height: Math.max(icon.height, textHeight) + Kirigami.Units.smallSpacing * 2
                hoverEnabled: true
                onEntered: listView.currentIndex = index
                onClicked: root.choose(index)

                Rectangle {
                    anchors.fill: parent
                    visible: del.ListView.isCurrentItem
                    color: listView.highlightColor
                }
                Components.AppIcon {
                    id: icon
                    x: Kirigami.Units.smallSpacing
                    y: Math.round((del.height - height) / 2)
                    size: Kirigami.Units.iconSizes.medium
                    file: del.modelData.iconFile
                    fallback: del.modelData.icon
                }
                Text {
                    id: name
                    x: icon.x + icon.width + Kirigami.Units.largeSpacing
                    y: Math.round((del.height - del.textHeight) / 2)
                    width: del.width - x - Kirigami.Units.smallSpacing
                    text: del.modelData.name
                    textFormat: Text.PlainText
                    color: listView.textColor
                    font: listView.nameFont
                    elide: Text.ElideRight
                }
                Text {
                    id: description
                    visible: text !== ""
                    x: name.x
                    y: name.y + name.height
                    width: name.width
                    text: del.modelData.description
                    textFormat: Text.PlainText
                    color: listView.textColor
                    font: listView.descriptionFont
                    opacity: 0.8
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
