/*
 * SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import './Components'

Item {
    id: root
    signal toggle
    signal toggleAppList
    height: Kirigami.Units.gridUnit * 2 + Kirigami.Units.largeSpacing

    ToolbarButton {
        id: appListButton
        source: "view-list-details-symbolic"
        hint: i18n("All Apps")
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        onActivated: root.toggleAppList()
    }
    ToolbarButton {
        source: "desktop-symbolic"
        hint: "Desktop"
        anchors.left: appListButton.right
        anchors.leftMargin: Kirigami.Units.largeSpacing
        anchors.verticalCenter: parent.verticalCenter
        onActivated: {
            root.toggle()
        }
    }
    Label {
        id: timeLabel
        text: Qt.formatDateTime(new Date(), "yyyy-MM-dd hh:mm")
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: Kirigami.Units.smallSpacing
        }
        height: parent.height
        horizontalAlignment: Qt.AlignHCenter
        verticalAlignment: Qt.AlignVCenter
        z: -1

        Timer {
            repeat: true
            interval: 10000
            Component.onCompleted: {
                start()
            }
            onTriggered: {
                timeLabel.text = Qt.formatDateTime(new Date(), "yyyy-MM-dd hh:mm")
            }
        }
    }
}
