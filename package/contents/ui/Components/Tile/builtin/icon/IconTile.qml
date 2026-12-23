// Modified by zakius for Tiled Start, 2026-12-11.
/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigami as Kirigami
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

    color: root.metadata.useCustomBack? root.metadata.backColor : root.iconColors?.background ?? "transparent"

    // Made by the grid only for the tiles that have one.
    readonly property bool hasBackgroundImage: metadata.useBackgroundImage
    onHasBackgroundImageChanged: {
        if (!hasBackgroundImage || root.children.length > 2)
            return
        container.controller.backgroundImage.createObject(root, { tile: root })
        icon.z = name.z = 1
    }

    // Loads off the main thread, before the menu first opens; Kirigami.Icon
    // would load on the first open, during layout.
    AppIcon {
        id: icon
        // The space above the name.
        readonly property real freeHeight: name.visible ? name.y : root.height
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round((freeHeight - size) / 2)
        visible: root.metadata.showIcon
        // Small, medium and large, as a share of the free area's shorter side.
        size: Math.round(Math.min(root.width, freeHeight) * [0.4, 0.6, 0.85][root.metadata.iconSize])
        file: root.container.controller.iconPaths[root.metadata.icon] || ""
        fallback: root.metadata.icon
    }

    // Text, not PlasmaComponents.Label, which attaches a theme object to
    // each tile.
    Text {
        id: name
        text: root.metadata.name
        textFormat: Text.PlainText
        horizontalAlignment: [Qt.AlignLeft, Qt.AlignHCenter, Qt.AlignRight][root.metadata.alignment]
        visible: root.metadata.showLabel && root.container.model.tileHeight > 1
        x: root.anchors.margins
        y: root.height - height - x
        width: root.width - 2 * x
        elide: Qt.ElideRight

        color: root.metadata.useCustomFront? root.metadata.frontColor : root.iconColors?.foreground ?? "white"
    }
}
