/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigamiaddons.formcard as FormCard
import ".." as Shared

FormCard.FormCardPage {
    anchors.fill: parent
    required property variant config

    FormCard.FormHeader { title: "General" }
    FormCard.FormCard {
        Shared.TileConfig.SizeFields {}
        Shared.TileConfig.SwitchField {
            text: "Show week number"
            key: "showWeeks"
        }
    }

    FormCard.FormHeader { title: "Appearance" }

    FormCard.FormCard {
        Shared.TileConfig.SwitchField {
            text: "Show Background"
            key: "showBackground"
        }
        Shared.TileConfig.NumberField {
            label: "Border width"
            from: 0
            key: "borderWidth"
        }
        Shared.TileConfig.CustomColor {
            text: "Use custom colors"
            key: "useCustomBorder"
            colorText: "Text and Border color"
            colorKey: "borderColor"
        }
    }
}
