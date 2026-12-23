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
    // The tile's switch, named by the defaults in tiles.json.
    readonly property string option: ["showLabel", "showIcon", "backCover"].find(key => key in config)

    // The fields of every editor. key names what they edit in the config of
    // the page they are in.
    component NumberField: FormCard.FormSpinBoxDelegate {
        required property string key
        value: config[key]
        from: 1
        to: 100
        onValueChanged: config[key] = value
    }
    component SwitchField: FormCard.FormSwitchDelegate {
        required property string key
        checked: config[key]
        onCheckedChanged: config[key] = checked
    }
    component ColorField: FormCard.FormColorDelegate {
        required property string key
        color: config[key]
        // Not for the same color by another name, such as a default "white".
        onColorChanged: if (!Qt.colorEqual(color, config[key])) config[key] = color.toString()
    }

    FormCard.FormHeader { title: i18n("General") }
    FormCard.FormCard {
        NumberField {
            label: i18n("Width")
            key: "width"
        }
        NumberField {
            label: i18n("Height")
            key: "height"
        }
    }

    FormCard.FormHeader { title: i18n("Appearance") }
    FormCard.FormCard {
        SwitchField {
            text: root.option === "showLabel" ? i18n("Show Label") : root.option === "showIcon" ? i18n("Show icon")
                : i18n("Use Album Cover as background")
            key: root.option
        }

        SwitchField {
            id: customBack
            text: i18n("Custom background")
            key: "useCustomBack"
        }
        ColorField {
            enabled: customBack.checked
            text: i18n("Background Color")
            key: "backColor"
        }
        SwitchField {
            id: customFront
            text: i18n("Custom icon color")
            key: "useCustomFront"
        }
        ColorField {
            enabled: customFront.checked
            text: i18n("Icon Color")
            key: "frontColor"
        }
    }
}
