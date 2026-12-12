// Modified by zakius for Tiled Start, 2026-12-11.
/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigami as Kirigami

// A hovered tile's tint and outline. A plain rectangle: the gradient outline
// that followed the mouse held offscreen textures for every tile, about
// 8 MB for eight tiles.
Rectangle {
    property var mouseArea

    visible: mouseArea ? mouseArea.containsMouse : false
    color: Qt.alpha(Kirigami.Theme.textColor, mouseArea && mouseArea.pressed ? 4 / 16 : 1 / 16)
    border.color: Qt.alpha(Kirigami.Theme.textColor, 8 / 16)
    border.width: 1
}
