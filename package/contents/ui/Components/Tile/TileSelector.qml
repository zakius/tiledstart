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
        connectedSources: []
        onNewData: function(source, data) {
            disconnectSource(source)
            if (data.stderr) {
                root.controller.showError(data.stderr)
                return
            }
            let jsdata = data.stdout + data.stderr
            if (jsdata != "") {
                root.statusDialog.text = jsdata
            } else {
                root.controller.getTiles()
                root.statusDialog.text = "Successfully installed"
            }
            root.statusDialog.open()
        }

        function install(file) {
            const script = Utils.localArgument(Qt.resolvedUrl("../scripts/tileInstaller.py"))
            root.installer.connectSource("python3 -B " + script + " " + Utils.localArgument(file))
        }
    }

    property var statusDialog:Kirigami.Dialog {
        Component.onCompleted: background.radius = 0
        property alias text: statusDialogLabel.text
        ColumnLayout {
            PlasmaComponents.Label {
                id: statusDialogLabel
                Layout.fillWidth: true
                Layout.margins: Kirigami.Units.largeSpacing
            }
        }
    }

    property var fileDialog: FileDialog {
        currentFolder: StandardPaths.standardLocations(StandardPaths.DownloadLocation)[0]
        nameFilters: ["Tile zip archive (*.tile.zip)"]
        onAccepted: {
            root.installer.install(selectedFile.toString())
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
            onTriggered: root.fileDialog.open()
        }
    ]

    // "" lists the tile types; "apps" and "settings" list the programs or
    // settings pages a launcher tile can open, with a filter.
    property string picking: ""
    onClosed: {
        picking = ""
        filter.text = ""
    }
    onPickingChanged: {
        filter.text = ""
        listView.currentIndex = 0
        if (picking !== "")
            filter.forceActiveFocus()
    }

    readonly property var entries: {
        if (picking === "") {
            const sorted = root.tiles.slice().sort((a, b) => a.name.localeCompare(b.name))
            const files = root.controller.iconPaths
            return [
                { kind: "apps", name: i18n("Program"), description: i18n("A tile that opens an app"), icon: "application-x-executable" },
                { kind: "settings", name: i18n("Settings page"), description: i18n("A tile that opens a System Settings page"), icon: "preferences-system" },
                ...sorted.map(tile => ({
                    kind: "tile", name: tile.name, description: tile.description, icon: tile.icon, tile: tile
                }))
            ].map(entry => Object.assign(entry, { iconFile: files[entry.icon] || "" }))
        }
        const query = Match.fold(filter.text)
        const source = (picking === "apps" ? root.controller.pickableApps : root.controller.pickableSettings) || []
        return source.filter(entry => entry.name.includes(query) || entry.english.includes(query))
            .sort((a, b) => a.order - b.order)
            .map(entry => ({ kind: picking, name: entry.display, description: "", icon: entry.decoration, iconFile: entry.iconFile, entry: entry }))
    }

    function choose(index) {
        const chosen = entries[index]
        if (!chosen)
            return
        if (chosen.kind === "tile") {
            root.controller.createTile(chosen.tile, root.position.x, root.position.y)
        } else if (root.picking === "") {
            root.picking = chosen.kind
            return
        } else {
            // As the app list's "Add to Tiles" makes it.
            const entry = chosen.entry
            root.controller.addTile("icon", {
                name: entry.display,
                icon: (typeof entry.decoration === "string" && entry.decoration) || entry.iconFile || "",
                useCustomBack: false,
                useCustomFront: false,
                backColor: Kirigami.Theme.backgroundColor.toString(),
                frontColor: Kirigami.Theme.textColor.toString(),
                actionType: entry.command ? 1 : 0,
                action: entry.command || entry.favoriteId.replace("applications:", ""),
            }, 2, 2, root.position.x, root.position.y)
        }
        root.close()
    }

    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing

        RowLayout {
            visible: root.picking !== ""
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing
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

            model: root.entries
            Keys.onReturnPressed: root.choose(currentIndex)
            Keys.onEnterPressed: root.choose(currentIndex)

            delegate: MouseArea {
                id: del
                required property var modelData
                required property int index
                width: ListView.view.width
                height: row.implicitHeight + Kirigami.Units.smallSpacing * 2
                hoverEnabled: true
                onEntered: listView.currentIndex = index
                onClicked: root.choose(index)

                Rectangle {
                    anchors.fill: parent
                    visible: del.ListView.isCurrentItem
                    color: Qt.alpha(Kirigami.Theme.highlightColor, 0.3)
                }
                RowLayout {
                    id: row
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.smallSpacing
                    spacing: Kirigami.Units.largeSpacing
                    // Given a file, Kirigami.Icon still searched the whole
                    // icon theme for it, about 15 million instructions a row.
                    Components.AppIcon {
                        size: Kirigami.Units.iconSizes.medium
                        Layout.preferredWidth: size
                        Layout.preferredHeight: size
                        file: del.modelData.iconFile
                        fallback: del.modelData.icon
                    }
                    ColumnLayout {
                        spacing: 0
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: del.modelData.name
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: del.modelData.description
                            font: Kirigami.Theme.smallFont
                            opacity: 0.8
                            wrapMode: Text.Wrap
                        }
                    }
                }
            }
        }
    }
}
