/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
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

    property var alignModes: [Qt.AlignLeft, Qt.AlignHCenter, Qt.AlignRight]

    color: "transparent"

    Loader {
        id: iconLoader
        active: root.metadata.icon !== ""
        width: active ? Kirigami.Units.iconSizes.medium : 0
        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
        }
        sourceComponent: Item {
            AppIcon {
                anchors.centerIn: parent
                size: Math.round(parent.height * 0.75)
                file: root.container.controller.iconPaths[root.metadata.icon] || ""
                fallback: root.metadata.icon
            }
        }
    }

    PlasmaComponents.Label {
        id: textLabel
        text: root.metadata.name
        horizontalAlignment: root.alignModes[root.metadata.alignment]
        verticalAlignment: Qt.AlignVCenter

        anchors.left: iconLoader.right
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.top: parent.top
        anchors.margins: Kirigami.Units.smallSpacing
        elide: Qt.ElideRight


        color: Kirigami.Theme.textColor
    }
}
