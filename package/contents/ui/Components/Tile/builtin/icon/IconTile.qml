// Modified by zakius for Tiled Start, 2026-12-11.
/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import "../.."
import "../../.."

Rectangle {
    id: root
    anchors.fill: parent
    anchors.margins: Kirigami.Units.smallSpacing

    required property var metadata
    required property Tile container

    function activate() {
        if (metadata.actionType === 0 && !container.controller.appsView.runApp(root.metadata.action)) {
            container.controller.showError(i18n("%1 is unavailable. Edit or delete this tile.", metadata.name))
            return false
        }
        if (metadata.actionType === 1)
            container.controller.run(root.metadata.action)
    }

    readonly property string iconName: metadata.icon
    readonly property bool needsIconColors: !metadata.useCustomBack || !metadata.useCustomFront
    // Undefined until the grid has read them.
    readonly property var iconColors: container.controller.iconColors[iconName]
    onIconNameChanged: readIconColors()
    onNeedsIconColorsChanged: readIconColors()

    function readIconColors() {
        if (needsIconColors)
            container.controller.readIconColors(iconName)
    }

    // Background Image
    Image {
        id: backImage
        anchors.fill: parent
        visible: root.metadata.useBackgroundImage
        asynchronous: true

        // An Image loads its source even while hidden.
        source: root.metadata.useBackgroundImage ? root.metadata.backgroundImage : ""
        fillMode: [Image.Stretch, Image.PreserveAspectCrop, Image.PreserveAspectFit, Image.Pad][root.metadata.imageMode]
    }

    color: root.metadata.useCustomBack? root.metadata.backColor : root.iconColors?.background ?? "transparent"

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
        horizontalAlignment: [Qt.AlignLeft, Qt.AlignHCenter, Qt.AlignRight][root.metadata.alignment]
        visible: root.metadata.showLabel && root.container.model.tileHeight > 1
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: Kirigami.Units.smallSpacing
        }
        elide: Qt.ElideRight

        color: root.metadata.useCustomFront? root.metadata.frontColor : root.iconColors?.foreground ?? "white"
    }
}
