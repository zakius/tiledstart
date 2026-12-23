// Modified by zakius for Tiled Start, 2026-12-11.
/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Rectangle {
    id: sidebar
    z: 10
    required property var controller
    anchors {
        top: parent.top
        left: parent.left
        bottom: parent.bottom
        margins: Kirigami.Units.largeSpacing
    }
    width: parent.width * 0.25 - Kirigami.Units.largeSpacing * 2

    Kirigami.Theme.colorSet: Kirigami.Theme.Window
    Kirigami.Theme.inherit: false

    color: Kirigami.Theme.backgroundColor

    property QtObject content: editor
    property var currentPage

    visible: false

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        Button {
            text: i18n("Close")
            onClicked: sidebar.controller.closeEditor()
        }

        Item {
            id: editor
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
