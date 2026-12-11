/*
 SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard
import "../Components" as Utils

KCM.SimpleKCM {
    id: root
    property alias cfg_icon: icon.iconName
    property alias cfg_label: labelText.text
    property alias cfg_cellSize: cellSize.value
    property alias cfg_keepPanelVisible: keepPanelVisible.checked
    property alias cfg_searchSettings: searchSettings.checked
    property alias cfg_showAppList: showAppList.checked
    property string cfg_tiles
    property string cfg_tilesDefault

    FormCard.FormCardPage {
        FormCard.FormHeader {
            title: i18n("Icon")
        }
        FormCard.FormCard {
            Utils.FormIconDelegate {
                id: icon
                text: i18n("Icon")
            }

            FormCard.FormButtonDelegate {
                text: i18n("Reset Icon")
                onClicked: {
                    icon.iconName = "start-here-kde-symbolic"
                }
            }
            FormCard.FormDelegateSeparator {}
            FormCard.FormTextFieldDelegate {
                id: labelText
                label: "Label text"
            }
        }

        FormCard.FormHeader {
            title: i18n("Window")
        }
        FormCard.FormCard {
            FormCard.FormSwitchDelegate {
                id: keepPanelVisible
                text: i18n("Keep panels visible")
                description: i18n("Fill the screen except always-visible panels, instead of covering them")
            }
            FormCard.FormSwitchDelegate {
                id: showAppList
                text: i18n("Open with All Apps shown")
                description: i18n("Each time the menu opens, show the app list next to the tiles")
            }
        }

        FormCard.FormHeader {
            title: i18n("Search")
        }
        FormCard.FormCard {
            FormCard.FormSwitchDelegate {
                id: searchSettings
                text: i18n("Show settings pages")
                description: i18n("List matching System Settings pages below the apps")
            }
        }

        FormCard.FormHeader {
            title: i18n("Tiles")
        }
        FormCard.FormCard {
            FormCard.FormSpinBoxDelegate {
                id: cellSize
                label: i18n("Tile size")
                from: 0
                to: 40
                stepSize: 2
            }
            FormCard.FormButtonDelegate {
                text: i18n("Reset tiles")
                onClicked: {
                    root.cfg_tiles = root.cfg_tilesDefault
                    infoDial.open()
                }

                Kirigami.Dialog {
                    id: infoDial
                    title: i18n("Requires Re-Login")
                    RowLayout {
                        Layout.margins: Kirigami.Units.smallSpacing
                        Kirigami.Icon {
                            source: "dialog-warning-symbolic"
                            Layout.margins: Kirigami.Units.smallSpacing
                        }
                        Controls.Label {
                            id: dialLabel
                            text: "You need to log out and log back in for this to take effect."
                            Layout.margins: Kirigami.Units.smallSpacing
                        }
                    }
                }
            }
        }
    }
}
