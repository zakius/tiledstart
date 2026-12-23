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
        Shared.TileConfig.TextField {
            label: "Text"
            placeholderText: "Text to display on tile"
            key: "name"
        }
        Shared.TileConfig.SizeFields {}
        Shared.TileConfig.ImageField {
            key: "image"
            modeText: "Scaling Mode"
            modeKey: "mode"
        }
        Shared.TileConfig.CustomColor {
            text: "Custom text color"
            key: "useCustomFront"
            colorText: "Text Color"
            colorKey: "frontColor"
        }
    }
}
