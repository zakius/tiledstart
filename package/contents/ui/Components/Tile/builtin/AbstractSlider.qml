/*
 * SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import "../.."

GenericBackground {
    id: root
    property double cellSize: container.controller.cellSize

    property double sidepadding: metadata.height < 2 ? cellSize * 0.2 : cellSize * 0.4

    property alias value: slider.value
    property alias from: slider.from
    property alias to: slider.to
    // An icon name. SearchView.builtinTileIcons lists the ones to load from a file.
    property string icon
    property bool activatable: false

    signal adjusted()
    signal activated()

    AppIcon {
        id: icon
        visible: root.metadata.showIcon
        anchors {
            left: parent.left
            verticalCenter: parent.verticalCenter
            margins: root.sidepadding
        }
        size: Math.max(1, Math.round(Math.min(root.cellSize * 0.5, root.height - root.sidepadding * 2)))
        // Only the fallback can take the custom color.
        file: root.metadata.useCustomFront ? "" : root.container.controller.iconPaths[root.icon] || ""
        fallback: root.icon
        fallbackColor: root.metadata.useCustomFront ? root.metadata.frontColor : Kirigami.Theme.textColor

        MouseArea {
            anchors.fill: parent
            enabled: root.activatable
            onClicked: root.activated()
        }
    }

    // A template slider with plain rectangles: Plasma's Slider parses its SVG
    // theme frame on the first open.
    T.Slider {
        id: slider
        anchors {
            left: icon.right
            right: parent.right
            verticalCenter: parent.verticalCenter
            margins: root.sidepadding
        }
        implicitHeight: implicitHandleHeight
        hoverEnabled: true
        wheelEnabled: true
        snapMode: T.Slider.SnapAlways
        onMoved: root.adjusted()

        background: Rectangle {
            y: Math.round((slider.height - height) / 2)
            width: slider.width
            height: Kirigami.Units.smallSpacing
            radius: height / 2
            color: Qt.alpha(Kirigami.Theme.textColor, 0.25)

            Rectangle {
                width: slider.handle.x + slider.handle.width / 2
                height: parent.height
                radius: parent.radius
                color: Kirigami.Theme.highlightColor
            }
        }
        handle: Rectangle {
            x: Math.round(slider.visualPosition * (slider.width - width))
            y: Math.round((slider.height - height) / 2)
            implicitWidth: Kirigami.Units.gridUnit
            implicitHeight: Kirigami.Units.gridUnit
            radius: width / 2
            color: slider.pressed ? Kirigami.Theme.highlightColor : Kirigami.Theme.backgroundColor
            border.width: slider.visualFocus ? 2 : 1
            border.color: slider.hovered || slider.visualFocus ? Kirigami.Theme.highlightColor
                : Qt.alpha(Kirigami.Theme.textColor, 0.5)
        }
    }
}
