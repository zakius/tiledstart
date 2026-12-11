/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
Item {
    id: root
    property alias mouse: mouseArea

    required property variant model
    property real itemWidth: Kirigami.Units.gridUnit * 14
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

    // A list row fills its cell, so the highlight lines up with the search
    // field above it.
    readonly property bool listRow: root.itemController.listMode === true
    height: listRow ? GridView.view.cellHeight : content.implicitHeight
    width: listRow ? root.itemWidth : root.itemWidth - Kirigami.Units.gridUnit * 2

    RowLayout {
        id: content
        anchors.verticalCenter: parent.verticalCenter
        AppIcon {
            id: icon
            visible: !root.heading
            Layout.margins: Kirigami.Units.largeSpacing
            size: root.small ? Kirigami.Units.gridUnit : Kirigami.Units.gridUnit * 2
            // Search rows carry the file; app list rows look it up.
            file: root.model.iconFile !== undefined ? root.model.iconFile
                : root.itemController.iconFiles[String(root.model.favoriteId || "").replace("applications:", "")] || ""
            fallback: root.decoration
        }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: root.width - 5 * Kirigami.Units.largeSpacing - icon.implicitWidth
            Layout.margins:  Kirigami.Units.largeSpacing
            text: root.model.display
            elide: Qt.ElideRight
            opacity: root.heading ? 0.7 : 1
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
        if (root.heading)
            return
        const model = root.itemController.sourceModel
        if (model && "trigger" in model) {
            model.trigger(root.sourceRow, "", null)
            root.toggle()
        }
    }
}
