// Modified by zakius for Tiled Start, 2026-12-11.
/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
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
    FormCard.FormCard {
        Shared.TileConfig.ChoiceField {
            text: i18n("Text Align")
            model: [i18n("Left"), i18n("Center"), i18n("Right")]
            key: "alignment"
        }

        Shared.TileConfig.SwitchField {
            text: i18n("Show icon")
            key: "showIcon"
        }

        Shared.TileConfig.ChoiceField {
            text: i18n("Icon size")
            model: [i18n("Small"), i18n("Medium"), i18n("Large")]
            key: "iconSize"
        }

        Shared.TileConfig.SwitchField {
            text: i18n("Show name")
            key: "showLabel"
        }

        Shared.TileConfig.CustomColor {
            text: i18n("Custom background")
            key: "useCustomBack"
            colorText: i18n("Background Color")
            colorKey: "backColor"
        }
        Shared.TileConfig.CustomColor {
            text: i18n("Custom text color")
            key: "useCustomFront"
            colorText: i18n("Text Color")
            colorKey: "frontColor"
        }
        Utils.FormIconDelegate {
            iconName: config.icon
            onIconNameChanged: config.icon = iconName
        }
    }
    FormCard.FormHeader { title: i18n("Actions") }
    FormCard.FormCard {
        Shared.TileConfig.ChoiceField {
            id: actType
            text: i18n("Action Type")
            model: [i18n("Desktop File"), i18n("Command Line")]
            key: "actionType"
        }
        Shared.TileConfig.TextField {
            label: (actType.currentIndex == 0) ? i18n("File Path") : i18n("%1 Command", actType.model[1])
            key: "action"
        }
    }

    FormCard.FormHeader { title: i18n("Background Image") }

    FormCard.FormCard {
        Shared.TileConfig.SwitchField {
            id: imageBack
            text: i18n("Background Image")
            key: "useBackgroundImage"
        }
        Shared.TileConfig.ImageField {
            enabled: imageBack.checked
            key: "backgroundImage"
            modeText: "Background Scaling Mode"
            modeKey: "imageMode"
        }
    }
}
