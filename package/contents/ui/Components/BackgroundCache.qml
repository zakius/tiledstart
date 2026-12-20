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
// shows that file and never blurs. Without blur the menu shows the image
// itself. It lives in the panel button because
// grabToImage needs a shown window, and the menu's is hidden until opened.
// Zero-sized and clipping, so the blur being made never shows.
Item {
    id: root

    // The image to show, "" for none.
    property url file: ""
    // The size to load it at, undefined for its own: an unblurred image can be
    // far larger than the screen.
    property var sourceSize: undefined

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

    function fileUrl(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/")
    }

    // One run of the script for a burst of changes: the properties settling at
    // startup, steps of the blur setting, Plasma saving its config.
    Timer {
        id: updateTimer
        interval: 200
        onTriggered: {
            if (root.command === "")
                root.file = ""
            else
                executable.connectSource(root.command)
        }
    }
    onCommandChanged: {
        // A blur in progress follows the new settings but is named for the old.
        maker.job = null
        updateTimer.restart()
    }
    Component.onCompleted: updateTimer.restart()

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
            if (maker.job?.cache === result.cache)
                return
            maker.job = null
            if (result.source === "")
                root.file = ""
            else if (result.cache === "") {
                root.sourceSize = Qt.size(Screen.width * Screen.devicePixelRatio, Screen.height * Screen.devicePixelRatio)
                // The query makes a file overwritten in place load again.
                root.file = root.fileUrl(result.source) + "?" + result.mtime
            } else if (result.cached) {
                root.sourceSize = undefined
                root.file = "file://" + result.cache
            } else
                maker.job = result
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
            // The model signals a write to any file in the folder, and its
            // first listing: only new times of these files are a change.
            property var times: undefined
            function check() {
                let now = ""
                for (let i = 0; i < count; i++)
                    now += get(i, "fileName") + get(i, "fileModified").getTime() + " "
                if (times !== undefined && now !== times)
                    updateTimer.restart()
                times = now
            }
            onStatusChanged: if (status === FolderListModel.Ready) check()
            onDataChanged: check()
            onRowsInserted: check()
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
                source: root.fileUrl(canvas.job.source)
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
                        if (maker.job !== job)
                            return
                        if (result.saveToFile(job.cache)) {
                            root.sourceSize = undefined
                            root.file = "file://" + job.cache
                        } else
                            console.warn("background: cannot write", job.cache)
                        maker.job = null
                    }, Qt.size(canvas.width, canvas.height))
                }
            }
        }
    }
}
