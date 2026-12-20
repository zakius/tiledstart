// Modified by zakius for Tiled Start, 2026-12-11.
/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.kicker as Kicker
import "Components" as Components

Item {
    id: root

    property bool shouldHaveLabel: plasmoid.configuration.label != ""
    required property bool inPanel
    required property bool vertical

    readonly property var sizing: {
        let impWidth = buttonIcon.implicitWidth;
        if (shouldHaveLabel) {
            impWidth += buttonLabel.contentWidth + buttonLabel.Layout.leftMargin + buttonLabel.Layout.rightMargin;
        }

        // at least square, but can be wider/taller
        if (inPanel) {
            if (vertical) {
                return {
                    preferredWidth: buttonIcon.implicitWidth,
                };
            } else { // horizontal
                return {
                    preferredWidth: impWidth,
                };
            }
        } else {
            return {
                preferredWidth: impWidth,
            };
        }
    }

    Layout.minimumWidth: sizing.preferredWidth

    signal reset

    RowLayout{
        id: rootLayout
        anchors.fill: parent

        Kirigami.Icon {
            id: buttonIcon

            Layout.fillHeight: true
            Layout.minimumHeight: implicitHeight
            Layout.fillWidth: !root.shouldHaveLabel
            Layout.alignment: root.shouldHaveLabel ? Qt.AlignVCenter | Qt.AlignHCenter : Qt.AlignVCenter | Qt.AlignLeft
            source: plasmoid.configuration.icon
            active: mouseArea.containsMouse
            smooth: true
        }
        Label {
            id: buttonLabel
            visible: plasmoid.configuration.label != ""

            Layout.margins: Kirigami.Units.smallSpacing
            verticalAlignment: Qt.AlignVCenter

            text: plasmoid.configuration.label
        }
    }

    FullRepresentation {
        id: dashWindow
        backgroundFile: backgroundCache.item ? backgroundCache.item.file : ""
        backgroundSourceSize: backgroundCache.item ? backgroundCache.item.sourceSize : undefined
    }

    // From its file and only with a background image: its imports
    // (QtQuick.Effects, Qt.labs.folderlistmodel) cost memory at startup.
    Loader {
        id: backgroundCache
        active: plasmoid.configuration.useBackgroundImage
        source: "Components/BackgroundCache.qml"
    }

    // Writes the small app icon copies scripts/searchIndex.py asks for. A grab
    // needs a shown window, which the panel button has and the menu, while
    // closed, lacks. Each copy is made once; later the index hands it out.
    // The images go once all of them have reported.
    Item {
        width: 0
        height: 0
        clip: true
        Repeater {
            model: dashWindow.iconsToShrink
            delegate: Image {
                id: big
                required property var modelData
                width: Kirigami.Units.gridUnit * 2
                height: Kirigami.Units.gridUnit * 2
                sourceSize: Qt.size(width, height)
                asynchronous: true
                source: "file://" + modelData[0]
                onStatusChanged: {
                    const [file, small] = modelData
                    const report = saved => dashWindow.iconShrunk(file, small, saved)
                    if (status === Image.Error)
                        report(false)
                    else if (status === Image.Ready && !big.grabToImage(result => report(result.saveToFile(small))))
                        report(false)
                }
            }
        }
    }

    MouseArea
    {
        id: mouseArea

        anchors.fill: parent
        property bool wasExpanded: false;

        activeFocusOnTab: true
        hoverEnabled: !dashWindow.visible

        onClicked: {
            dashWindow.toggleWindow();
        }
    }

    Connections {
        target: Plasmoid
        enabled: dashWindow !== null

        function onActivated(): void {
            dashWindow.toggleWindow();
            //justOpenedTimer.start();
        }
    }
}
