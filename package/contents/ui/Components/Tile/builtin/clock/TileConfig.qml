// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import org.kde.kirigamiaddons.formcard as FormCard

FormCard.FormCardPage {
    required property var config
    required property Item tile
    anchors.fill: parent

    FormCard.FormHeader { title: i18n("Clock") }
    FormCard.FormCard {
        FormCard.FormSwitchDelegate {
            text: i18n("24-hour time")
            checked: config.use24Hour
            onToggled: config.use24Hour = checked
        }
        FormCard.FormSwitchDelegate {
            text: i18n("Show seconds")
            checked: config.showSeconds
            onToggled: config.showSeconds = checked
        }
        FormCard.FormSwitchDelegate {
            text: i18n("Show date")
            checked: config.showDate
            onToggled: config.showDate = checked
        }
        FormCard.FormSwitchDelegate {
            text: i18n("Show background")
            checked: config.showBackground
            onToggled: config.showBackground = checked
        }
        FormCard.FormSpinBoxDelegate {
            label: i18n("Width")
            from: 1
            to: 100
            value: config.width
            onValueModified: config.width = value
        }
        FormCard.FormSpinBoxDelegate {
            label: i18n("Height")
            from: 1
            to: 100
            value: config.height
            onValueModified: config.height = value
        }
    }
}
