// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import org.kde.kirigamiaddons.formcard as FormCard
import ".." as Shared

FormCard.FormCardPage {
    required property var config
    required property Item tile
    anchors.fill: parent

    FormCard.FormHeader { title: i18n("Clock") }
    FormCard.FormCard {
        Shared.TileConfig.SwitchField {
            text: i18n("24-hour time")
            key: "use24Hour"
        }
        Shared.TileConfig.SwitchField {
            text: i18n("Show seconds")
            key: "showSeconds"
        }
        Shared.TileConfig.SwitchField {
            text: i18n("Show date")
            key: "showDate"
        }
        Shared.TileConfig.SwitchField {
            text: i18n("Show background")
            key: "showBackground"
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
}
