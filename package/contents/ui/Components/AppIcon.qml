/*
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigami as Kirigami

// An app icon. Loads the file the search index resolved off the main thread,
// where Kirigami.Icon would rasterize it on the main thread and stall typing.
// Without a file it falls back to Kirigami.Icon.
Image {
    id: root
    property string file
    property var fallback
    property int size: Kirigami.Units.gridUnit * 2
    // Recolors a one-color fallback icon. A file keeps its own colors.
    property color fallbackColor: "transparent"

    width: size
    height: size
    source: file !== "" ? "file://" + file : ""
    // The same size as SearchView's preloaded copy, which the pixmap
    // cache then returns at once.
    sourceSize: Qt.size(size, size)
    asynchronous: true

    // Made only when needed: even with no source, a Kirigami.Icon runs an
    // icon lookup in every layout pass, which made the first open stall.
    Loader {
        active: root.file === ""
        sourceComponent: Kirigami.Icon {
            width: root.size
            height: root.size
            source: root.fallback
            color: root.fallbackColor
        }
    }
}
