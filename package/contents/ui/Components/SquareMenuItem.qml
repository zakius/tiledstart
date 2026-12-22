/*
 SPDX-License-Identifier: LGPL-2.1-or-later
 */
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

// A menu entry for SquareMenu: a plain square highlight instead of the
// theme's rounded one.
PlasmaComponents.MenuItem {
    id: root
    leftPadding: Kirigami.Units.smallSpacing * 2
    rightPadding: Kirigami.Units.smallSpacing * 2
    topPadding: Kirigami.Units.smallSpacing
    bottomPadding: Kirigami.Units.smallSpacing
    // Plasma's check mark, built from SVGs for every entry, though none here
    // can be checked.
    indicator: null
    background: Rectangle {
        color: root.highlighted ? Qt.alpha(Kirigami.Theme.highlightColor, 0.3) : "transparent"
    }
}
