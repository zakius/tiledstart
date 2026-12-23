/**
 * Taken from Plasma.Flex.Hub by zayronxio
 * SPDX-FileCopyrightText: 2025 zayronxio
 * SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 * SPDX-License-Identifier: LGPL-3.0-or-later
 **/

import org.kde.plasma.private.mpris as Mpris

Mpris.Mpris2Model {
    readonly property string trackName: currentPlayer?.track ?? ""
    readonly property string albumName: currentPlayer?.album ?? ""
    readonly property string artistName: currentPlayer?.artist ?? ""
    readonly property bool isPlaying: currentPlayer?.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property url cover: currentPlayer?.artUrl ?? ""

    function nextTrack() {
        currentPlayer?.Next();
    }
    function playPause() {
        currentPlayer?.PlayPause();
    }
    function prevTrack() {
        currentPlayer?.Previous();
    }
}
