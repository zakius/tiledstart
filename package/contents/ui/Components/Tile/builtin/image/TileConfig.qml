/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtCore
import org.kde.kirigamiaddons.formcard as FormCard
import ".." as Shared
import QtQuick.Dialogs as Dialogs

FormCard.FormCardPage {
    id: root
    anchors.fill: parent
    required property variant config

    FormCard.FormHeader { title: "General" }
    FormCard.FormCard {
        FormCard.FormTextFieldDelegate {
            label: "Text"
            placeholderText: "Text to display on tile"
            text: config.name
            onTextChanged: config.name = text
        }
        Shared.TileConfig.NumberField {
            label: "Width"
            key: "width"
        }
        Shared.TileConfig.NumberField {
            label: "Height"
            key: "height"
        }
        FormCard.FormTextFieldDelegate {
            id: imagePath
            label: "Image Path"
            placeholderText: "Path to the image"
            text: config.image
            onTextChanged: config.image = text
        }
        FormCard.FormButtonDelegate {
            text: "Select Image"
            onClicked: imageDialog.open()
        }
        Dialogs.FileDialog {
            id: imageDialog
            currentFolder: StandardPaths.standardLocations(StandardPaths.PicturesLocation)[0]
            onAccepted: imagePath.text = selectedFile.toString()
        }

        FormCard.FormComboBoxDelegate {
            text: "Scaling Mode"
            model:["Stretch", "Crop and Fit", "Fit Inside", "No scaling"]
            currentIndex: config.mode
            onCurrentIndexChanged: config.mode = currentIndex
        }
        Shared.TileConfig.SwitchField {
            id: customFront
            text: "Custom text color"
            key: "useCustomFront"
        }
        Shared.TileConfig.ColorField {
            enabled: customFront.checked
            text: "Text Color"
            key: "frontColor"
        }
    }
}
