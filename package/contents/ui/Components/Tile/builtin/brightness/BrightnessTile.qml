/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import ".."

AbstractSlider {
    id: root

    BrightnessSource {
        id: brightness
    }

    from: 0
    value: brightness.brightness
    to: brightness.maxBrightness

    icon: "brightness-high-symbolic"

    // In steps of a hundredth, so that a drag sends few changes.
    onAdjusted: brightness.set(Math.round(value / to * 100) * to / 100)
}
