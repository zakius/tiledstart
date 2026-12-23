/*
    SPDX-FileCopyrightText: 2013-2017 Jan Grulich <jgrulich@redhat.com>

    SPDX-License-Identifier: LGPL-2.1-only OR LGPL-3.0-only OR LicenseRef-KDE-Accepted-LGPL
*/

import QtQuick 2.2
import org.kde.kquickcontrolsaddons 2.0 as KQuickControlsAddons
import org.kde.kirigami 2.20 as Kirigami
import org.kde.plasma.extras 2.0 as PlasmaExtras
import org.kde.plasma.components 3.0 as PlasmaComponents3

MouseArea {
    id: root

    height: rows.implicitHeight

    // A ConnectionDetailsModel, or before Plasma 6.6 a list with each label
    // followed by its value.
    property var details: []

    acceptedButtons: Qt.RightButton

    onPressed: mouse => {
        const row = rows.childAt(mouse.x, mouse.y);
        if (row?.detail.detailValue && mouse.x > width / 2) {
            contextMenu.text = row.detail.detailValue;
            contextMenu.visualParent = root;
            contextMenu.open(mouse.x, mouse.y);
        }
    }

    KQuickControlsAddons.Clipboard {
        id: clipboard
    }

    PlasmaExtras.Menu {
        id: contextMenu
        property string text

        PlasmaExtras.MenuItem {
            text: i18n("Copy")
            icon: "edit-copy"
            onClicked: clipboard.content = contextMenu.text
        }
    }

    Column {
        id: rows
        width: parent.width
        spacing: Kirigami.Units.smallSpacing / 4

        Repeater {
            model: root.details.length === undefined ? root.details : root.details.length / 2

            Item {
                id: row
                readonly property var detail: root.details.length === undefined ? model
                    : { detailLabel: root.details[2 * index], detailValue: root.details[2 * index + 1] }
                readonly property real half: (width - Kirigami.Units.smallSpacing) / 2

                width: rows.width
                height: label.implicitHeight

                PlasmaComponents3.Label {
                    id: label
                    width: row.detail.isSection ? row.width : row.half
                    elide: Text.ElideMiddle
                    font: Kirigami.Theme.smallFont
                    horizontalAlignment: row.detail.isSection ? Text.AlignHCenter : Text.AlignRight
                    text: row.detail.isSection ? row.detail.sectionTitle : `${row.detail.detailLabel}:`
                    textFormat: Text.PlainText
                    opacity: 0.6
                }
                PlasmaComponents3.Label {
                    x: row.width - width
                    width: row.half
                    elide: Text.ElideRight
                    font: Kirigami.Theme.smallFont
                    text: row.detail.detailValue ?? ""
                    textFormat: Text.PlainText
                }
            }
        }
    }
}
