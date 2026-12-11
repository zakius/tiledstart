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
    // Icon name to icon file, from the search index.
    property var iconPaths: ({})
    height: Kirigami.Units.gridUnit * 2 + Kirigami.Units.largeSpacing

    PlasmaComponents.ToolButton {
        id: appListButton
        text: i18n("All apps")
        // AppIcon, not icon.source: the button's own Kirigami.Icon searched
        // the icon theme for the name even when given the file.
        contentItem: Row {
            spacing: Kirigami.Units.smallSpacing
            AppIcon {
                anchors.verticalCenter: parent.verticalCenter
                size: Kirigami.Units.iconSizes.smallMedium
                file: root.iconPaths["view-list-details-symbolic"] || ""
                fallback: "view-list-details-symbolic"
            }
            PlasmaComponents.Label {
                anchors.verticalCenter: parent.verticalCenter
                text: appListButton.text
            }
        }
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
