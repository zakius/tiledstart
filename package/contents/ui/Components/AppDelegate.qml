// Modified by zakius for Tiled Start, 2026-12-12.
/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
Item {
    id: root
    property alias mouse: mouseArea

    required property variant model
    property bool small: false
    required property variant itemController
    // The row in itemController.sourceModel; search results carry it as a role.
    readonly property int sourceRow: model.row !== undefined ? model.row : model.index
    // Search results put group headings in the list as rows.
    readonly property bool heading: model.kind === "heading"
    // Search rows don't carry the icon; their sourceModel looks it up.
    readonly property var decoration: model.decoration !== undefined ? model.decoration
        : root.itemController.sourceModel.decorationFor ? root.itemController.sourceModel.decorationFor(root.sourceRow) : ""
    signal toggle

    width: root.itemController.width
    height: heading ? label.implicitHeight + content.spacing : content.implicitHeight

    // Placed by hand rather than by a RowLayout, which lays the row out
    // again in an extra pass whenever a search changes its text.
    Item {
        id: content
        readonly property real spacing: Kirigami.Units.largeSpacing
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        implicitHeight: Math.max(icon.size, label.implicitHeight) + 2 * spacing

        AppIcon {
            id: icon
            visible: !root.heading
            x: content.spacing
            anchors.verticalCenter: parent.verticalCenter
            size: root.small ? Kirigami.Units.gridUnit : Kirigami.Units.gridUnit * 2
            // Search rows carry the file; app list rows look it up.
            file: root.model.iconFile !== undefined ? root.model.iconFile
                : root.itemController.iconFiles[String(root.model.favoriteId || "").replace("applications:", "")] || ""
            fallback: root.decoration
        }
        // Text, not PlasmaComponents.Label, with color and font size from the
        // controller: a Label, like any use of the Kirigami theme here,
        // attaches a theme object to each row, and every one recomputed its
        // colors when the menu first showed.
        Text {
            id: label
            color: root.itemController.textColor
            x: root.heading ? content.spacing : icon.x + icon.size + 3 * content.spacing
            anchors.verticalCenter: parent.verticalCenter
            // The free width, not min(implicitWidth, ...): reading
            // implicitWidth laid the text out a second time on each new
            // text. Left aligned, the wider box draws the same.
            width: content.width - x - content.spacing
            text: root.model.display
            // App names are not markup; this also skips the rich text check.
            textFormat: Text.PlainText
            elide: Qt.ElideRight
            font.weight: root.heading ? Font.DemiBold : Font.Normal
            font.pointSize: root.itemController.fontPointSize * (root.heading ? 0.9 : 1)
            opacity: root.heading ? 0.8 : 1
        }
    }

    MouseArea{
        id: mouseArea
        anchors.fill: parent
        acceptedButtons: Qt.RightButton | Qt.LeftButton
        onClicked: function (mouse) {
            if (root.heading) {
                return
            } else if (mouse.button == Qt.RightButton) {
                root.itemController.showContextMenu(root)
            } else {
                root.trigger()
            }
        }
    }

    Keys.onPressed: event => {
        if ((event.key === Qt.Key_Enter || event.key === Qt.Key_Return)) {
            event.accepted = true
            root.trigger()
        }
    }

    function trigger() {
        if (root.heading || root.sourceRow < 0)
            return
        const model = root.itemController.sourceModel
        if (model && "trigger" in model) {
            if (model.trigger(root.sourceRow, "", null) === false)
                return
            root.toggle()
        }
    }
}
