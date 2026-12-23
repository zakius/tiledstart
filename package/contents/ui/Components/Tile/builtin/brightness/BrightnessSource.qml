/**
 * Taken from Plasma.Flex.Hub by zayronxio
 * SPDX-FileCopyrightText: 2025 zayronxio
 * SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 * SPDX-License-Identifier: LGPL-3.0-or-later
 **/

import QtQuick
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.private.brightnesscontrolplugin

ScreenBrightnessControl {
    id: root
    isSilent: false

    // The first screen's { displayName, brightness, maxBrightness }.
    property var mainScreen
    readonly property int brightness: mainScreen?.brightness ?? 0
    readonly property int maxBrightness: mainScreen?.maxBrightness ?? 100

    function set(value) {
        value = Math.max(maxBrightness > 100 ? 1 : 0, value)
        if (mainScreen && value !== brightness)
            setBrightness(mainScreen.displayName, value)
    }

    readonly property Connections screens: Connections {
        target: root.displays

        function update() {
            const read = role => target.data(target.index(0, 0), target.KItemModels.KRoleNames.role(role))
            root.mainScreen = target.rowCount() === 0 ? undefined : {
                displayName: read("displayName"),
                brightness: read("brightness"),
                maxBrightness: read("maxBrightness"),
            }
        }
        function onDataChanged() { update(); }
        function onModelReset() { update(); }
        function onRowsInserted() { update(); }
        function onRowsMoved() { update(); }
        function onRowsRemoved() { update(); }
    }
}
