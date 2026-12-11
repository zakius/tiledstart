/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as Plasma5Support
import "../.."
import "../../.."

Rectangle {
    id: root
    anchors.fill: parent
    anchors.margins: Kirigami.Units.smallSpacing

    required property var metadata
    required property Tile container

    property var fillModes: [Image.Stretch, Image.PreserveAspectCrop, Image.PreserveAspectFit, Image.Pad]
    property var alignModes: [Qt.AlignLeft, Qt.AlignHCenter, Qt.AlignRight]

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: function(source, data) {
            disconnectSource(source)
        }

        function exec(cmd) {
            executable.connectSource(cmd)
        }
    }

    function activate() {
        if (metadata.actionType === 0)
            container.controller.appsView.runApp(root.metadata.action)
        if (metadata.actionType === 1)
            executable.exec(root.metadata.action)
    }

    Component.onCompleted: {
        if (!root.metadata.useCustomBack) {
            root.metadata.backColor = root.iconBackground.toString()
        }
        if (!root.metadata.useCustomFront) {
            root.metadata.frontColor = root.iconForeground.toString()
        }
    }

    // The icon's colors. An ImageColors keeps the icon and its color
    // clusters for as long as it lives, so one is made per read and dropped
    // once it has the colors.
    property color iconBackground: "transparent"
    property color iconForeground: "white"
    Loader {
        id: colorReader
        active: false
        sourceComponent: Kirigami.ImageColors {
            source: root.metadata.icon
            onPaletteChanged: {
                root.iconBackground = background
                root.iconForeground = foreground
                Qt.callLater(() => colorReader.active = false)
            }
        }
    }

    /* This timer is required to prevent multiple refreshes of the imageColors object.
     * Otherwise it refreshes too many times and crash when usin a path as an icon
     */
    Timer {
        id: iconTimer
        interval: 1000
        repeat: false
        triggeredOnStart: true
        onTriggered: {
            colorReader.active = false
            colorReader.active = true
        }
    }

    onMetadataChanged: {
        iconTimer.restart()
    }

    // BUG: Multiple consecutive refreshes when using a file path causes SegmentationFault
    // Worked around by using a timer to stagger the refreshes
    // Background Image
    Image {
        id: backImage
        anchors.fill: parent
        visible: root.metadata.useBackgroundImage

        // An Image loads its source even while hidden.
        source: root.metadata.useBackgroundImage ? root.metadata.backgroundImage : ""
        fillMode: root.fillModes[root.metadata.imageMode]
        // Decoded at the tile's size, not the photo's: a 12 MP photo held
        // 48 MB. Pad shows the image at its own size, so it keeps it.
        sourceSize: fillMode === Image.PreserveAspectCrop || fillMode === Image.PreserveAspectFit
            ? Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio) : undefined
    }

    color: root.metadata.useCustomBack? root.metadata.backColor : root.iconBackground

    Item {
        visible: root.metadata.showIcon
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            bottom: textLabel.visible ? textLabel.top : parent.bottom
        }
        // Loads off the main thread, before the menu first opens; Kirigami.Icon
        // would load on the first open, during layout.
        AppIcon {
            anchors.centerIn: parent
            // Small, medium and large, as a share of the free area's shorter side.
            size: Math.round(Math.min(parent.width, parent.height) * [0.4, 0.6, 0.85][root.metadata.iconSize])
            file: root.container.controller.iconPaths[root.metadata.icon] || ""
            fallback: root.metadata.icon
        }

    }

    PlasmaComponents.Label {
        id: textLabel
        text: root.metadata.name
        horizontalAlignment: root.alignModes[root.metadata.alignment]
        visible: root.metadata.showLabel && root.container.model.tileHeight > 1
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: Kirigami.Units.smallSpacing
        }
        elide: Qt.ElideRight

        color: root.metadata.useCustomFront? root.metadata.frontColor : root.iconForeground
    }
}
