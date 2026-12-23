// Modified by zakius for Tiled Start, 2026-12-11.
/*
 * SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigami as Kirigami
import ".."

Rectangle {
    id: root
    anchors.fill: parent
    anchors.margins: Kirigami.Units.smallSpacing

    required property var metadata
    required property Tile container

    // For the items inside: each one that reads the theme itself attaches a
    // theme object of its own.
    readonly property color textColor: Kirigami.Theme.textColor
    readonly property color highlightColor: Kirigami.Theme.highlightColor
    readonly property color backgroundColor: Kirigami.Theme.backgroundColor
    readonly property color frontColor: metadata.useCustomFront ? metadata.frontColor : textColor

    color: root.metadata.useCustomBack? root.metadata.backColor : backgroundColor
}
