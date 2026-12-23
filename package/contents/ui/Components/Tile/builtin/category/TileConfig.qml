/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigamiaddons.formcard as FormCard
import ".." as Shared
import "../../../" as Utils

FormCard.FormCardPage {
    anchors.fill: parent
    required property variant config

    FormCard.FormHeader { title: i18n("General") }
    FormCard.FormCard {
        Shared.TileConfig.TextField {
            label: i18n("Name")
            placeholderText: i18n("Name to display on tile")
            key: "name"
        }
        Shared.TileConfig.SizeFields {}
    }

    FormCard.FormHeader { title: i18n("Appearance") }

    Shared.TileConfig.ChoiceField {
        text: i18n("Text Align")
        model: [i18n("Left"), i18n("Center"), i18n("Right")]
        key: "alignment"
    }

    FormCard.FormCard {
        Utils.FormIconDelegate {
            iconName: config.icon
            onIconNameChanged: config.icon = iconName
        }
    }

    FormCard.FormHeader { title: i18n("Grouping") }
    FormCard.FormCard {
        Shared.TileConfig.SwitchField {
            text: i18n("Enable tile grouping")
            description: i18n("When enabled, tiles positioned directly below will be attached to this tile.")
            key: "grouping"
        }
    }
}
