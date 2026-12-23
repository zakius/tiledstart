/*
 SPDX-License-Identifier: LGPL-2.1-or-later
 */
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

// A menu entry for SquareMenu: an icon and a text.
T.MenuItem {
    id: root
    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: implicitContentHeight + topPadding + bottomPadding
    leftPadding: Kirigami.Units.smallSpacing * 2
    // With the room Plasma's entries leave for a submenu arrow.
    rightPadding: leftPadding + Kirigami.Units.iconSizes.medium
    verticalPadding: Kirigami.Units.smallSpacing
    hoverEnabled: true
    // Alt and the letter Kirigami underlines.
    Kirigami.MnemonicData.controlType: Kirigami.MnemonicData.MenuItem
    Kirigami.MnemonicData.label: text
    Shortcut {
        sequence: root.Kirigami.MnemonicData.sequence
        onActivated: root.clicked()
    }
    background: Rectangle {
        color: root.highlighted ? Qt.alpha(Kirigami.Theme.highlightColor, 0.3) : "transparent"
    }
    contentItem: Item {
        implicitWidth: label.x + Math.ceil(label.implicitWidth)
        implicitHeight: icon.height
        Kirigami.Icon {
            id: icon
            x: Kirigami.Units.smallSpacing + 5
            width: height
            height: Math.max(label.implicitHeight, Kirigami.Units.iconSizes.small)
            source: root.icon.name
        }
        Text {
            id: label
            x: icon.x + icon.width + 5
            anchors.verticalCenter: parent.verticalCenter
            text: root.Kirigami.MnemonicData.richTextLabel
            font: root.font
            color: Kirigami.Theme.textColor
        }
    }
}
