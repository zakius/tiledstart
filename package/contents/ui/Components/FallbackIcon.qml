// SPDX-License-Identifier: LGPL-2.1-or-later
import org.kde.kirigami as Kirigami

// What AppIcon shows without a file.
Kirigami.Icon {
    anchors.fill: parent
    source: parent.fallback
    color: parent.fallbackColor
}
