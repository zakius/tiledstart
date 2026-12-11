/*
 * SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import './Components'

Item {
    id: root
    signal toggleAppList
    height: Kirigami.Units.gridUnit * 2 + Kirigami.Units.largeSpacing

    PlasmaComponents.ToolButton {
        id: appListButton
        icon.name: "view-list-details-symbolic"
        text: i18n("All apps")
        checked: plasmoid.configuration.showAppList
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        onClicked: root.toggleAppList()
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
