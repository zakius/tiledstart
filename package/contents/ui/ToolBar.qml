/*
 * SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Controls
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import './Components'

Item {
    id: root
    signal toggleAppList
    // Icon name to icon file, from the search index.
    property var iconPaths: ({})
    property bool appListShown
    height: Kirigami.Units.gridUnit * 2 + Kirigami.Units.largeSpacing

    // A template button with a plain frame: Plasma's ToolButton parsed its
    // SVG theme frame on the first open, 9 ms on main.
    T.AbstractButton {
        id: appListButton
        text: i18n("All apps")
        hoverEnabled: true
        activeFocusOnTab: true
        padding: Kirigami.Units.smallSpacing * 2
        implicitWidth: implicitContentWidth + leftPadding + rightPadding
        implicitHeight: implicitContentHeight + topPadding + bottomPadding
        Keys.onReturnPressed: clicked()
        Keys.onEnterPressed: clicked()
        background: Rectangle {
            radius: Kirigami.Units.cornerRadius
            color: appListButton.checked || appListButton.down ? Qt.alpha(Kirigami.Theme.highlightColor, 0.3)
                : appListButton.hovered ? Qt.alpha(Kirigami.Theme.highlightColor, 0.15) : "transparent"
            border.width: appListButton.checked || appListButton.hovered || appListButton.visualFocus ? 1 : 0
            border.color: Kirigami.Theme.highlightColor
        }
        // AppIcon loads the file the index resolved; a Kirigami.Icon would
        // search the icon theme for the name.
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
        checked: root.appListShown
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
