/*
 * SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import "../.."

GenericBackground {
    id: root
    property bool toggled
    // An icon name. SearchView.builtinTileIcons lists the ones to load from a file.
    property string icon
    property alias text: label.text

    Component.onCompleted: {
        container.toggleOnActivate = false
    }

    Rectangle {
        visible: root.toggled
        anchors.fill: parent
        radius: parent.radius
        color: Kirigami.Theme.highlightColor
        opacity: 0.3
    }

    Item {
        anchors {
            top: parent.top
            bottom: label.visible ? label.top : parent.bottom
            horizontalCenter: parent.horizontalCenter
            margins: Kirigami.Units.mediumSpacing
        }

        AppIcon {
            anchors.centerIn: parent
            size: Math.max(1, Math.min(Kirigami.Units.iconSizes.medium, parent.height))
            // Only the fallback can take the custom color.
            file: root.metadata.useCustomFront ? "" : root.container.controller.iconPaths[root.icon] || ""
            fallback: root.icon
            fallbackColor: root.metadata.useCustomFront ? root.metadata.frontColor : Kirigami.Theme.textColor
        }
    }

    PlasmaComponents.Label {
        id: label
        visible: root.metadata.width > 1 && root.metadata.height > 1 && root.metadata.showLabel
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: Kirigami.Units.mediumSpacing
        }
        horizontalAlignment: Qt.AlignHCenter
    }
}
