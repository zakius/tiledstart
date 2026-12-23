// Modified by zakius for Tiled Start, 2026-12-23.
/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtCore
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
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
    component TextField: FormCard.FormTextFieldDelegate {
        required property string key
        text: config[key]
        onTextChanged: config[key] = text
    }
    component ImageField: ColumnLayout {
        property alias key: path.key
        property alias modeText: mode.text
        property alias modeKey: mode.key
        spacing: 0
        TextField {
            id: path
            label: "Image Path"
            placeholderText: "Path to the image"
        }
        FormCard.FormButtonDelegate {
            text: "Select Image"
            onClicked: dialog.open()
        }
        Dialogs.FileDialog {
            id: dialog
            currentFolder: StandardPaths.standardLocations(StandardPaths.PicturesLocation)[0]
            onAccepted: path.text = selectedFile.toString()
        }
        ChoiceField {
            id: mode
            model: ["Stretch", "Crop and Fit", "Fit Inside", "No scaling"]
        }
    }
    component SizeFields: ColumnLayout {
        spacing: 0
        NumberField {
            label: i18n("Width")
            key: "width"
        }
        NumberField {
            label: i18n("Height")
            key: "height"
        }
    }
    component SwitchField: FormCard.FormSwitchDelegate {
        required property string key
        checked: config[key]
        onCheckedChanged: config[key] = checked
    }
    // Unlike FormComboBoxDelegate, builds the menu only when it opens.
    component ChoiceField: FormCard.AbstractFormDelegate {
        id: choice
        required property string key
        required property var model
        property alias currentIndex: box.currentIndex
        background: null
        focusPolicy: Qt.NoFocus
        onClicked: {
            box.popup.open();
            box.forceActiveFocus(Qt.PopupFocusReason);
        }
        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing
            QQC2.Label {
                Layout.fillWidth: true
                text: choice.text
                color: choice.enabled ? Kirigami.Theme.textColor : Kirigami.Theme.disabledTextColor
                wrapMode: Text.Wrap
                Accessible.ignored: true
            }
            QQC2.ComboBox {
                id: box
                Layout.fillWidth: true
                model: choice.model
                delegate: QQC2.MenuItem {
                    required property string modelData
                    required property int index
                    implicitWidth: Kirigami.Units.gridUnit * 16
                    text: modelData
                    highlighted: box.highlightedIndex === index
                }
                currentIndex: config[choice.key]
                onCurrentIndexChanged: config[choice.key] = currentIndex
            }
        }
    }
    component CustomColor: ColumnLayout {
        property alias text: custom.text
        property alias key: custom.key
        property alias colorText: picker.text
        required property string colorKey
        spacing: 0
        SwitchField { id: custom }
        FormCard.FormColorDelegate {
            id: picker
            enabled: custom.checked
            color: config[colorKey]
            // Not for the same color by another name, such as a default "white".
            onColorChanged: if (!Qt.colorEqual(color, config[colorKey])) config[colorKey] = color.toString()
        }
    }

    FormCard.FormHeader { title: i18n("General") }
    FormCard.FormCard {
        SizeFields {}
    }

    FormCard.FormHeader { title: i18n("Appearance") }
    FormCard.FormCard {
        SwitchField {
            text: root.option === "showLabel" ? i18n("Show Label") : root.option === "showIcon" ? i18n("Show icon")
                : i18n("Use Album Cover as background")
            key: root.option
        }

        CustomColor {
            text: i18n("Custom background")
            key: "useCustomBack"
            colorText: i18n("Background Color")
            colorKey: "backColor"
        }
        CustomColor {
            text: i18n("Custom icon color")
            key: "useCustomFront"
            colorText: i18n("Icon Color")
            colorKey: "frontColor"
        }
    }
}
