/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import org.kde.plasma.private.brightnesscontrolplugin
import org.kde.plasma.workspace.dbus as DBus
import ".."

AbstractToggle {
    id: root

    toggled: Boolean(nightLight.properties.running)
    DBus.Properties {
        id: nightLight
        busType: DBus.BusType.Session
        service: "org.kde.KWin.NightLight"
        path: "/org/kde/KWin/NightLight"
        iface: "org.kde.KWin.NightLight"
    }

    function activate(mouse) {
        NightLightInhibitor.toggleInhibition()
    }

    icon: root.toggled ? "redshift-status-on" : "redshift-status-off"
    text: "Nightlight"
}
