/*
 SPDX-License-Identifier: LGPL-2.1-or-later
 */
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import QtQuick.Effects
import Qt.labs.folderlistmodel
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support

// The menu's background image, blurred once into a small file in
// ~/.cache/tiledstart/ (scripts/background.py names it), so the menu only
// shows that file and never blurs. It lives in the panel button because
// grabToImage needs a shown window, and the menu's is hidden until opened.
// Zero-sized and clipping, so the blur being made never shows.
Item {
    id: root

    // The blurred image to show, "" for none.
    property url file: ""

    width: 0
    height: 0
    clip: true

    readonly property real blur: Plasmoid.configuration.backgroundImageBlur / 100
    // The blur runs on a copy this many times smaller, which the menu scales
    // back up: a blurred image has no detail to lose. Weak blurs shrink less.
    readonly property int shrink: Math.max(1, Math.min(4, Math.round(blur * 8)))
    readonly property bool useWallpaper: Plasmoid.configuration.useWallpaper

    // Dark as Plasma's image wallpaper decides it, for packages' dark variants.
    SystemPalette {
        id: palette
    }
    readonly property bool dark: (palette.window.r * 11 + palette.window.g * 16 + palette.window.b * 5) / 32 < 192 / 255

    function shellQuote(text) {
        return "'" + String(text).replace(/'/g, "'\\''") + "'"
    }
    readonly property string script: Qt.resolvedUrl("scripts/background.py").toString().replace("file://", "")
    readonly property string command: Plasmoid.configuration.useBackgroundImage
        ? "python3 " + [script, useWallpaper ? "" : Plasmoid.configuration.backgroundImage,
            Plasmoid.containment.screen, Screen.width, Screen.height, Plasmoid.configuration.backgroundImageBlur, dark ? 1 : 0].map(shellQuote).join(" ")
        : ""

    function update() {
        if (command === "")
            file = ""
        else
            executable.connectSource(command)
    }
    onCommandChanged: update()
    Component.onCompleted: update()

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: function(source, data) {
            disconnectSource(source)
            if (source !== root.command)
                return
            let result
            try {
                result = JSON.parse(data.stdout)
            } catch (e) {
                console.warn("background.py:", data.stderr)
                return
            }
            if (result.source === "")
                root.file = ""
            else if (result.cached)
                root.file = "file://" + result.cache
            else {
                // a fresh maker for each job
                maker.job = null
                maker.job = result
            }
        }
    }

    // Plasma writes the wallpaper to its applets file, saved by renaming a
    // new copy over it, which this folder model sees.
    Loader {
        active: Plasmoid.configuration.useBackgroundImage && root.useWallpaper
        sourceComponent: FolderListModel {
            folder: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation)
            nameFilters: ["plasma-org.kde.plasma.desktop-appletsrc", "kactivitymanagerdrc"]
            showDirs: false
            onDataChanged: root.update()
            onRowsInserted: root.update()
        }
    }

    // Blurs job.source into job.cache, the way the menu blurred it live at
    // full size. On the smaller copy MultiEffect blurs less than its scaled
    // radius suggests; twice that radius matched the old look in the harness.
    Loader {
        id: maker
        property var job: null
        active: job !== null
        sourceComponent: Item {
            id: canvas
            width: Math.round(Screen.width / root.shrink)
            height: Math.round(Screen.height / root.shrink)
            readonly property var job: maker.job

            Image {
                id: image
                anchors.fill: parent
                visible: false
                asynchronous: true
                cache: false
                source: "file://" + canvas.job.source.split("/").map(encodeURIComponent).join("/")
                sourceSize: Qt.size(canvas.width, canvas.height)
                fillMode: Image.PreserveAspectCrop
                onStatusChanged: {
                    if (status === Image.Error) {
                        console.warn("background: cannot read", canvas.job.source)
                        root.file = ""
                        maker.job = null
                    }
                }
            }
            MultiEffect {
                source: image
                anchors.fill: image
                anchors.margins: -blurMax
                blurEnabled: true
                blurMax: Math.min(64, 128 / root.shrink)
                blur: root.blur
            }

            // Grabbed after a frame has drawn the blur.
            Connections {
                target: canvas.Window.window
                enabled: image.status === Image.Ready
                function onFrameSwapped() {
                    enabled = false
                    const job = canvas.job
                    canvas.grabToImage(result => {
                        if (result.saveToFile(job.cache))
                            root.file = "file://" + job.cache
                        else
                            console.warn("background: cannot write", job.cache)
                        if (maker.job === job)
                            maker.job = null
                    }, Qt.size(canvas.width, canvas.height))
                }
            }
        }
    }
}
