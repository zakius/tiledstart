// Modified by zakius for Tiled Start, 2026-12-12.
/*
 * SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */
import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

Item {
    id: root
    width: Kirigami.Units.gridUnit * 1.5 + Kirigami.Units.largeSpacing * 2
    height: width
    // An icon name, loaded from iconPaths' file when it has one.
    property string source
    property var iconPaths: ({})
    property string hint
    activeFocusOnTab: true

    signal activated

    AppIcon {
        id: icon
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        size: Math.round(width)
        file: root.iconPaths[root.source] || ""
        fallback: root.source
        z: 1
    }

    // The attached ToolTip is one instance shared by every button.
    ToolTip.text: root.hint
    ToolTip.visible: mouseArea.containsMouse

    Keys.onReturnPressed: {
        root.activated()
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            root.activated()
        }
        z: 2
    }

    Rectangle {
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        height: parent.width
        color: Kirigami.Theme.highlightColor
        opacity: mouseArea.containsMouse || root.activeFocus ? 1 : 0
    }
}
