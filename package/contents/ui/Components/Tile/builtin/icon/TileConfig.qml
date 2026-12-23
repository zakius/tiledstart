// Modified by zakius for Tiled Start, 2026-12-11.
/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigamiaddons.formcard as FormCard
import ".." as Shared
import "../../../" as Utils
import QtQuick.Dialogs as Dialogs
import QtCore

FormCard.FormCardPage {
    id: root
    anchors.fill: parent
    required property variant config

    FormCard.FormHeader { title: i18n("General") }
    FormCard.FormCard {
        FormCard.FormTextFieldDelegate {
            label: i18n("Name")
            placeholderText: i18n("Name to display on tile")
            text: config.name
            onTextChanged: config.name = text
        }
        Shared.TileConfig.NumberField {
            label: i18n("Width")
            key: "width"
        }
        Shared.TileConfig.NumberField {
            label: i18n("Height")
            key: "height"
        }
    }

    FormCard.FormHeader { title: i18n("Appearance") }
    FormCard.FormCard {
        FormCard.FormComboBoxDelegate {
            text: i18n("Text Align")
            model: [i18n("Left"), i18n("Center"), i18n("Right")]
            currentIndex: config.alignment
            onCurrentIndexChanged: config.alignment = currentIndex
        }

        Shared.TileConfig.SwitchField {
            text: i18n("Show icon")
            key: "showIcon"
        }

        FormCard.FormComboBoxDelegate {
            text: i18n("Icon size")
            model: [i18n("Small"), i18n("Medium"), i18n("Large")]
            currentIndex: config.iconSize
            onCurrentIndexChanged: config.iconSize = currentIndex
        }

        Shared.TileConfig.SwitchField {
            text: i18n("Show name")
            key: "showLabel"
        }

        Shared.TileConfig.SwitchField {
            id: customBack
            text: i18n("Custom background")
            key: "useCustomBack"
        }
        Shared.TileConfig.ColorField {
            enabled: customBack.checked
            text: i18n("Background Color")
            key: "backColor"
        }
        Shared.TileConfig.SwitchField {
            id: customFront
            text: i18n("Custom text color")
            key: "useCustomFront"
        }
        Shared.TileConfig.ColorField {
            enabled: customFront.checked
            text: i18n("Text Color")
            key: "frontColor"
        }
        Utils.FormIconDelegate {
            text: i18n("Icon")
            iconName: config.icon
            onIconNameChanged: config.icon = iconName
        }
    }
    FormCard.FormHeader { title: i18n("Actions") }
    FormCard.FormCard {
        FormCard.FormComboBoxDelegate {
            id: actType
            text: i18n("Action Type")
            model: [i18n("Desktop File"), i18n("Command Line")]
            currentIndex: config.actionType
            onCurrentIndexChanged: config.actionType = currentIndex
        }
        FormCard.FormTextFieldDelegate {
            label: (actType.currentIndex == 0) ? i18n("File Path") : i18n("%1 Command", actType.currentText)
            text: config.action
            onTextChanged: config.action = text
        }
    }

    FormCard.FormHeader { title: i18n("Background Image") }

    FormCard.FormCard {
        Shared.TileConfig.SwitchField {
            id: imageBack
            text: i18n("Background Image")
            key: "useBackgroundImage"
        }
        FormCard.FormTextFieldDelegate {
            id: imagePath
            enabled: imageBack.checked
            label: "Image Path"
            placeholderText: "Path to the image"
            text: config.backgroundImage
            onTextChanged: config.backgroundImage = text
        }
        FormCard.FormButtonDelegate {
            enabled: imageBack.checked
            text: "Select Image"
            onClicked: imageDialog.open()
        }
        Dialogs.FileDialog {
            id: imageDialog
            currentFolder: StandardPaths.standardLocations(StandardPaths.PicturesLocation)[0]
            onAccepted: imagePath.text = selectedFile.toString()
        }
        FormCard.FormComboBoxDelegate {
            text: "Background Scaling Mode"
            enabled: imageBack.checked
            model:["Stretch", "Crop and Fit", "Fit Inside", "No scaling"]
            currentIndex: config.imageMode
            onCurrentIndexChanged: config.imageMode = currentIndex
        }
    }
}
