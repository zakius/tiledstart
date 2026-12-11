/*
 SPDX-License-Identifier: LGPL-2.1-or-later
 */
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

// A Plasma menu drawn as a plain square frame, like everything in the menu
// that isn't round. Plasma's frame comes from the theme, rounded, and is at
// least two rows tall, which left a gap under a one-item menu.
PlasmaComponents.Menu {
    id: root
    margins: 0
    padding: 1
    background: Rectangle {
        implicitWidth: Kirigami.Units.gridUnit * 8
        color: Kirigami.Theme.backgroundColor
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.2)
    }
}
