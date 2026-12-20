// Modified by zakius for Tiled Start, 2026-12-11.
/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import ".."
import "../../.."

GenericBackground {
    id: root
    clip: true

    SourceMultimedia {
        id: player
    }

    property color defaultBack: root.metadata.useCustomBack? root.metadata.backColor : Kirigami.Theme.backgroundColor
    property color defaultFront: root.metadata.useCustomFront? root.metadata.frontColor : Kirigami.Theme.textColor

    color: defaultBack

    // The cover to show. It follows the player only while the menu is open,
    // so tracks that play meanwhile don't decode theirs.
    property url shownCover
    readonly property bool hasCover: shownCover.toString() !== "" && cover.status !== Image.Error
    readonly property bool menuOpen: Window.window !== null && Window.window.visible
    readonly property url playerCover: player.cover
    function updateCover() {
        if (menuOpen)
            shownCover = playerCover
    }
    onMenuOpenChanged: updateCover()
    onPlayerCoverChanged: updateCover()

    // Same source, size and fill mode as the cover below, so both share one
    // decoded image.
    Image {
        anchors.fill: parent
        visible: root.metadata.backCover
        source: root.shownCover
        sourceSize: Qt.size(512, 512)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true

        // In the background color, so that the text stays readable on it.
        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(root.defaultBack, 0.75)
        }
    }

    Image {
        id: cover
        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
            margins: Kirigami.Units.largeSpacing
        }
        width: height
        source: root.shownCover
        sourceSize: Qt.size(512, 512)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Loader {
        anchors.centerIn: cover
        active: !root.hasCover && player.trackName !== ""
        sourceComponent: AppIcon {
            size: Math.max(1, Math.min(Kirigami.Units.iconSizes.medium, cover.height))
            file: root.metadata.useCustomFront ? "" : root.container.controller.iconPaths[fallback] || ""
            fallback: "emblem-music-symbolic"
            fallbackColor: root.defaultFront
        }
    }

    // A template button with a plain frame, as Plasma's Button parses its SVG
    // theme frame on the first open.
    component PlayerButton: T.AbstractButton {
        id: button
        required property string iconName
        implicitWidth: Kirigami.Units.gridUnit * 2
        implicitHeight: Kirigami.Units.gridUnit * 2
        hoverEnabled: true
        Accessible.name: text
        background: Rectangle {
            color: button.down ? Qt.alpha(Kirigami.Theme.highlightColor, 0.3)
                : button.hovered ? Qt.alpha(Kirigami.Theme.highlightColor, 0.15) : "transparent"
            border.width: button.hovered || button.visualFocus ? 1 : 0
            border.color: Kirigami.Theme.highlightColor
        }
        contentItem: Item {
            AppIcon {
                anchors.centerIn: parent
                size: Kirigami.Units.iconSizes.smallMedium
                file: root.container.controller.iconPaths[button.iconName] || ""
                fallback: button.iconName
            }
        }
    }

    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing
        anchors {
            verticalCenter: parent.verticalCenter
            left: cover.right
            right: buttons.left
            margins: Kirigami.Units.mediumSpacing
        }
        PlasmaComponents.Label {
            text: player.trackName || "No Media Playing"
            Layout.fillWidth: true
            font.weight: Font.Bold
            elide: Qt.ElideRight
        }
        PlasmaComponents.Label {
            visible: player.albumName !== "" || player.artistName !== ""
            text: player.albumName + " | " + player.artistName
            Layout.fillWidth: true
            elide: Qt.ElideRight
        }
    }

    RowLayout {
        id: buttons
        spacing: Kirigami.Units.smallSpacing
        anchors {
            verticalCenter: parent.verticalCenter
            right: parent.right
            margins: Kirigami.Units.mediumSpacing
        }
        PlayerButton {
            iconName: "media-seek-backward"
            text: i18n("Previous track")
            onClicked: player.prevTrack()
        }
        PlayerButton {
            iconName: player.isPlaying ? "media-playback-pause" : "media-playback-start"
            text: player.isPlaying ? i18n("Pause") : i18n("Play")
            onClicked: player.playPause()
        }
        PlayerButton {
            iconName: "media-seek-forward"
            text: i18n("Next track")
            onClicked: player.nextTrack()
        }
    }
}
