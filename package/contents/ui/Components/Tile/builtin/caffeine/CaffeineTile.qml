// Modified by zakius for Tiled Start, 2026-12-11.
/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import ".."

AbstractToggle {
    id: root

    property variant inhibitor: undefined
    // requestedInhibitions is the 6.8 name.
    toggled: inhibitor ? inhibitor.isManuallyInhibited || (inhibitor.inhibitions ?? inhibitor.requestedInhibitions).length > 0 : false

    function activate(mouse) {
        if (!inhibitor) return
            if (!toggled) {
                const reason = i18n("The battery applet has enabled suppressing sleep and screen locking");
                inhibitor.inhibit(reason)
            } else {
                inhibitor.uninhibit()
            }
    }

    // Plasma 6.3 and 6.8 have InhibitionControl, versions between them
    // PowerManagementControl. The one that loads tells, where the version
    // would have to be polled from ksystemstats.
    Component.onCompleted: {
        for (const type of ["PowerManagementControl", "InhibitionControl"]) {
            try {
                inhibitor = Qt.createQmlObject(`import org.kde.plasma.private.batterymonitor; ${type} {}`, root)
                return
            } catch (e) {}
        }
        console.error("Caffeine tile: no known power management type in this Plasma version")
    }

    icon: "system-lock-screen-symbolic"
    text: "Caffeine"
}
