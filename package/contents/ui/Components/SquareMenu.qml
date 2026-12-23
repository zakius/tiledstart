/*
 SPDX-License-Identifier: LGPL-2.1-or-later
 */
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

// A plain square menu, like everything in the menu that isn't round. A
// template, as Plasma's Menu loads its SVG theme for a scroll bar, and its
// entries search the icon theme for a submenu arrow none here shows: three
// quarters of the first right-click.
T.Menu {
    id: root
    margins: 0
    padding: Kirigami.Units.smallSpacing
    implicitWidth: Math.max(implicitBackgroundWidth, contentItem.implicitWidth + 2 * padding)
    implicitHeight: contentItem.implicitHeight + 2 * padding
    // Measured on the entries, as the menu's contentWidth and the view's
    // contentHeight miss ones a Repeater adds late.
    function total(of) {
        let result = 0
        for (let i = 0; i < count; i++)
            result = of(result, itemAt(i))
        return result
    }
    contentItem: ListView {
        implicitWidth: root.total((width, entry) => Math.max(width, entry.implicitWidth))
        implicitHeight: root.total((height, entry) => height + entry.implicitHeight)
        model: root.contentModel
        currentIndex: root.currentIndex
        interactive: contentHeight > height
        clip: interactive
        keyNavigationWraps: true
    }
    background: Rectangle {
        implicitWidth: Kirigami.Units.gridUnit * 8
        color: Kirigami.Theme.backgroundColor
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.2)
    }
    enter: Transition {
        OpacityAnimator { from: 0; to: 1; duration: Kirigami.Units.shortDuration }
    }
    exit: Transition {
        OpacityAnimator { from: 1; to: 0; duration: Kirigami.Units.shortDuration }
    }
}
