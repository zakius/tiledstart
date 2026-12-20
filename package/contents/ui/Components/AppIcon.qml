/*
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigami as Kirigami

// An app icon. Loads the file the search index resolved off the main thread,
// where Kirigami.Icon would rasterize it on the main thread and stall typing.
// Without a file it falls back to Kirigami.Icon.
Item {
    id: root
    property string file
    property var fallback
    property int size: Kirigami.Units.gridUnit * 2
    // Recolors a one-color fallback icon. A file keeps its own colors.
    property color fallbackColor: "transparent"

    implicitWidth: size
    implicitHeight: size

    Image {
        anchors.fill: parent
        visible: root.file !== ""
        source: root.file !== "" ? "file://" + root.file : ""
        // The same size as SearchView's preloaded copy, which the pixmap
        // cache then returns at once.
        sourceSize: Qt.size(root.size, root.size)
        asynchronous: true
    }

    // Made only when needed: even with no source, a Kirigami.Icon runs an
    // icon lookup in every layout pass, which made the first open stall.
    Loader {
        anchors.fill: parent
        active: root.file === ""
        sourceComponent: Kirigami.Icon {
            source: root.fallback
            color: root.fallbackColor
        }
    }
}
