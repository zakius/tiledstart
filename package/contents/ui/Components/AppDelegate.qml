// Modified by zakius for Tiled Start, 2026-12-12.
/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigami as Kirigami
Item {
    id: root
    required property variant model
    required property variant itemController
    // The row in itemController.sourceModel; search results carry it as a role.
    function sourceRow() {
        return model.row !== undefined ? model.row : model.index
    }
    // Search results put group headings in the list as rows.
    readonly property bool heading: model.kind === "heading"
    // Search rows don't carry the icon; their sourceModel looks it up.
    function decoration() {
        return model.decoration !== undefined ? model.decoration : itemController.sourceModel.decorationFor(sourceRow())
    }

    readonly property real spacing: Kirigami.Units.largeSpacing
    width: root.itemController.width
    // Placed by hand rather than by a RowLayout, which lays the row out
    // again in an extra pass whenever a search changes its text.
    height: heading ? label.implicitHeight + spacing : Math.max(icon.size, label.implicitHeight) + 2 * spacing

    AppIcon {
        id: icon
        visible: !root.heading
        x: root.spacing
        y: Math.round((root.height - height) / 2)
        // Search rows carry the file; app list rows look it up.
        file: root.model.iconFile !== undefined ? root.model.iconFile
            : root.itemController.iconFiles[String(root.model.favoriteId || "").replace("applications:", "")] || ""
        fallback: file ? "" : root.decoration()
    }
    // Text, not PlasmaComponents.Label, with color and font size from the
    // controller: a Label, like any use of the Kirigami theme here,
    // attaches a theme object to each row, and every one recomputed its
    // colors when the menu first showed.
    Text {
        id: label
        color: root.itemController.textColor
        x: root.heading ? root.spacing : icon.x + icon.size + 3 * root.spacing
        y: Math.round((root.height - height) / 2)
        // The free width, not min(implicitWidth, ...): reading
        // implicitWidth laid the text out a second time on each new
        // text. Left aligned, the wider box draws the same.
        width: root.width - x - root.spacing
        text: root.model.display
        // App names are not markup; this also skips the rich text check.
        textFormat: Text.PlainText
        elide: Qt.ElideRight
        font.weight: root.heading ? Font.DemiBold : Font.Normal
        font.pointSize: root.itemController.fontPointSize * (root.heading ? 0.9 : 1)
        opacity: root.heading ? 0.8 : 1
    }
}
