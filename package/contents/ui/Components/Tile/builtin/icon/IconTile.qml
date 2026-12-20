// Modified by zakius for Tiled Start, 2026-12-11.
/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as Plasma5Support
import "../.."
import "../../.."

Rectangle {
    id: root
    anchors.fill: parent
    anchors.margins: Kirigami.Units.smallSpacing

    required property var metadata
    required property Tile container

    property var fillModes: [Image.Stretch, Image.PreserveAspectCrop, Image.PreserveAspectFit, Image.Pad]
    property var alignModes: [Qt.AlignLeft, Qt.AlignHCenter, Qt.AlignRight]

    Loader {
        id: executable
        active: root.metadata.actionType === 1
        sourceComponent: Plasma5Support.DataSource {
            engine: "executable"
            onNewData: source => disconnectSource(source)
        }
    }

    function activate() {
        if (metadata.actionType === 0 && !container.controller.appsView.runApp(root.metadata.action)) {
            container.controller.showError(i18n("%1 is unavailable. Edit or delete this tile.", metadata.name))
            return false
        }
        if (metadata.actionType === 1)
            executable.item.connectSource(root.metadata.action)
    }

    // The icon's colors. An ImageColors keeps the icon and its color
    // clusters for as long as it lives, so one is made per read and dropped
    // once it has the colors.
    property color iconBackground: "transparent"
    property color iconForeground: "white"
    // The icon the colors above belong to.
    property string colorsIcon: ""
    readonly property string iconName: metadata.icon
    readonly property bool needsIconColors: !metadata.useCustomBack || !metadata.useCustomFront
    onIconNameChanged: Qt.callLater(readIconColors)
    onNeedsIconColorsChanged: Qt.callLater(readIconColors)

    function readIconColors() {
        colorReader.active = false
        colorReader.active = needsIconColors && iconName !== colorsIcon
    }

    Loader {
        id: colorReader
        active: false
        sourceComponent: Kirigami.ImageColors {
            property string icon
            // Set once, not bound: an ImageColors crashes when its source
            // changes while it still loads an image file.
            Component.onCompleted: {
                icon = root.iconName
                source = icon
            }
            onPaletteChanged: {
                root.iconBackground = background
                root.iconForeground = foreground
                root.colorsIcon = icon
                Qt.callLater(root.readIconColors)
            }
        }
    }

    // Background Image
    Image {
        id: backImage
        anchors.fill: parent
        visible: root.metadata.useBackgroundImage
        asynchronous: true

        // An Image loads its source even while hidden.
        source: root.metadata.useBackgroundImage ? root.metadata.backgroundImage : ""
        fillMode: root.fillModes[root.metadata.imageMode]
    }

    color: root.metadata.useCustomBack? root.metadata.backColor : root.iconBackground

    Item {
        visible: root.metadata.showIcon
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            bottom: textLabel.visible ? textLabel.top : parent.bottom
        }
        // Loads off the main thread, before the menu first opens; Kirigami.Icon
        // would load on the first open, during layout.
        AppIcon {
            anchors.centerIn: parent
            // Small, medium and large, as a share of the free area's shorter side.
            size: Math.round(Math.min(parent.width, parent.height) * [0.4, 0.6, 0.85][root.metadata.iconSize])
            file: root.container.controller.iconPaths[root.metadata.icon] || ""
            fallback: root.metadata.icon
        }

    }

    PlasmaComponents.Label {
        id: textLabel
        text: root.metadata.name
        horizontalAlignment: root.alignModes[root.metadata.alignment]
        visible: root.metadata.showLabel && root.container.model.tileHeight > 1
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: Kirigami.Units.smallSpacing
        }
        elide: Qt.ElideRight

        color: root.metadata.useCustomFront? root.metadata.frontColor : root.iconForeground
    }
}
