// Modified by zakius for Tiled Start, 2026-12-23.
/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigamiaddons.formcard as FormCard

// The editor of the tiles that have a size, one switch and two colors.
FormCard.FormCardPage {
    id: root
    anchors.fill: parent
    required property variant config
    // The tile's switch, named by the defaults in its tile.json.
    readonly property string option: ["showLabel", "showIcon", "backCover"].find(key => key in config)

    FormCard.FormHeader {
        title: i18n("General")
    }
    FormCard.FormCard {
        FormCard.FormSpinBoxDelegate {
            label: i18n("Width")
            value: config.width
            from: 1
            to: 100
            stepSize: 1
            onValueChanged: {
                config.width = value
            }
        }
        FormCard.FormSpinBoxDelegate {
            label: i18n("Height")
            value: config.height
            from: 1
            to: 100
            stepSize: 1
            onValueChanged: {
                config.height = value
            }
        }
    }

    FormCard.FormHeader {
        title: i18n("Appearance")
    }
    FormCard.FormCard {
        FormCard.FormSwitchDelegate {
            text: root.option === "showLabel" ? i18n("Show Label") : root.option === "showIcon" ? i18n("Show icon")
                : i18n("Use Album Cover as background")
            checked: config[root.option]
            onCheckedChanged: {
                config[root.option] = checked
            }
        }

        FormCard.FormSwitchDelegate {
            id: customBack
            text: i18n("Custom background")
            checked: config.useCustomBack
            onCheckedChanged: {
                config.useCustomBack = checked
            }
        }
        FormCard.FormColorDelegate {
            enabled: customBack.checked
            text: i18n("Background Color")
            color: config.backColor
            onColorChanged: {
                config.backColor = color.toString()
            }
        }
        FormCard.FormSwitchDelegate {
            id: customFront
            text: i18n("Custom icon color")
            checked: config.useCustomFront
            onCheckedChanged: {
                config.useCustomFront = checked
            }
        }
        FormCard.FormColorDelegate {
            enabled: customFront.checked
            text: i18n("Icon Color")
            color: config.frontColor
            onColorChanged: {
                config.frontColor = color.toString()
            }
        }
    }
}
