/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import ".."
import org.kde.notificationmanager as NotificationManager

AbstractToggle {
    id: root

    NotificationManager.Settings {
        id: notificationSettings
    }

    toggled: checkInhibition()

    function activate(mouse) {
        if (checkInhibition()) {
            notificationSettings.notificationsInhibitedUntil = undefined;
            notificationSettings.revokeApplicationInhibitions();

            // overrules current mirrored screen setup, updates again when screen configuration
            notificationSettings.screensMirrored = false;
            notificationSettings.save();

            return;
        }

        let d = new Date();
        d.setFullYear(d.getFullYear()+1)

        notificationSettings.notificationsInhibitedUntil = d
        notificationSettings.save()
    }

    function checkInhibition() {
        const settings = notificationSettings
        return NotificationManager.Server.valid
            && (settings.notificationsInhibitedUntil.getTime() > Date.now()
                || settings.notificationsInhibitedByApplication
                || (settings.inhibitNotificationsWhenFullscreen && settings.fullscreenFocused)
                || (settings.inhibitNotificationsWhenScreensMirrored && settings.screensMirrored))
    }

    icon: root.toggled? "notifications-disabled" : "notifications"
    text: "Don't Disturb"
}
