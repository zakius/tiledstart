/*
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Controls as Controls
import QtQml.Models
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as Plasma5Support

// Search results in two groups: items whose shown or English name contains
// the query, then items that matched on their description or keywords.
FocusScope {
    id: root

    property var model
    property string query
    // Storage id ("org.kde.dolphin.desktop") to the untranslated Name.
    property var englishNames: ({})

    property bool listMode: false

    signal addTile(metadata: variant)
    signal toggle
    signal exitUp
    signal exitRight

    function nameMatches(item) {
        const query = root.query.toLowerCase()
        if (String(item.display).toLowerCase().includes(query))
            return true
        const id = String(item.favoriteId || "").replace("applications:", "")
        const english = root.englishNames[id]
        return english !== undefined && english.toLowerCase().includes(query)
    }

    // KRunner fills results in bursts as its runners finish, and each burst
    // removes and re-adds rows. Shown directly, every keystroke flickers
    // through partial lists and rebuilds every row and icon. Instead, wait
    // for the bursts to settle and write the result over the shown rows.
    DelegateModel {
        id: source
        model: root.model
        items.onChanged: root.schedulePublish()
    }
    ListModel { id: bestList; dynamicRoles: true }
    ListModel { id: otherList; dynamicRoles: true }

    // Source row to its "favoriteId display" key, as last published.
    property var publishedKeys: []
    property string publishedQuery
    property real firstChange: 0

    onQueryChanged: schedulePublish()
    onEnglishNamesChanged: schedulePublish()

    // Waits 30 ms after the last change, but at most 100 ms after the first.
    function schedulePublish() {
        const now = Date.now()
        if (!publishTimer.running)
            firstChange = now
        if (now - firstChange < 100)
            publishTimer.restart()
    }

    Timer {
        id: publishTimer
        interval: 30
        onTriggered: root.publish()
    }

    function keyOf(m) {
        return (m.favoriteId || "") + " " + m.display
    }

    function publish() {
        const best = []
        const other = []
        const keys = []
        for (let i = 0; i < source.items.count; i++) {
            const m = source.items.get(i).model
            const row = { row: i, display: m.display, decoration: m.decoration, favoriteId: m.favoriteId || "" }
            keys.push(keyOf(row));
            (root.nameMatches(row) ? best : other).push(row)
        }
        root.publishedKeys = keys
        write(bestList, best)
        write(otherList, other)
        if (root.publishedQuery !== root.query && root.activeFocus)
            root.focusResults()
        root.publishedQuery = root.query
    }

    // Writes over existing rows so their delegates stay.
    function write(list, rows) {
        for (let i = 0; i < rows.length; i++) {
            if (i < list.count)
                list.set(i, rows[i])
            else
                list.append(rows[i])
        }
        if (list.count > rows.length)
            list.remove(rows.length, list.count - rows.length)
    }

    // The source row now holding what the view showed at publishedRow, or -1.
    function currentRow(publishedRow) {
        const key = root.publishedKeys[publishedRow]
        for (let i = 0; i < source.items.count; i++) {
            if (keyOf(source.items.get(i).model) === key)
                return i
        }
        return -1
    }

    // Stands in for root.model in the views: their rows are published rows.
    QtObject {
        id: launcher
        function trigger(row, actionId, argument) {
            const current = root.currentRow(row)
            return current >= 0 && root.model.trigger(current, actionId, argument)
        }
        function actionsFor(row) {
            const current = root.currentRow(row)
            if (current < 0)
                return null
            const m = source.items.get(current).model
            return m.hasActionList ? m.actionList : null
        }
    }

    onActiveFocusChanged: {
        if (activeFocus && !best.activeFocus && !other.activeFocus)
            focusResults()
    }

    function focusResults() {
        if (bestList.count > 0)
            best.focusFirst()
        else
            other.focusFirst()
    }

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: function(source, data) {
            disconnectSource(source)
            try {
                root.englishNames = JSON.parse(data.stdout)
            } catch (e) {
                console.warn("appNames.py:", data.stderr)
            }
        }
    }

    Component.onCompleted: {
        const script = Qt.resolvedUrl("scripts/appNames.py").toString().replace("file://", "")
        executable.connectSource("python3 '" + script + "'")
    }

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: column.height
        clip: true
        Controls.ScrollBar.vertical: Controls.ScrollBar {}

        Column {
            id: column
            width: flick.width

            AppView {
                id: best
                width: parent.width
                height: implicitHeight
                fitContent: true
                listMode: root.listMode
                model: bestList
                sourceModel: launcher
                visible: bestList.count > 0
                onExitDown: other.focusFirst()
                onExitRight: root.exitRight()
                onExitUp: root.exitUp()
                onAddTile: metadata => root.addTile(metadata)
                onToggle: root.toggle()
            }

            PlasmaComponents.Label {
                visible: otherList.count > 0 && bestList.count > 0
                text: i18n("Other matches")
                opacity: 0.7
                leftPadding: Kirigami.Units.largeSpacing
                topPadding: Kirigami.Units.largeSpacing * 2
                bottomPadding: Kirigami.Units.largeSpacing
            }

            AppView {
                id: other
                width: parent.width
                height: implicitHeight
                fitContent: true
                listMode: root.listMode
                model: otherList
                sourceModel: launcher
                visible: otherList.count > 0
                onExitUp: bestList.count > 0 ? best.focusLast() : root.exitUp()
                onExitRight: root.exitRight()
                onAddTile: metadata => root.addTile(metadata)
                onToggle: root.toggle()
            }
        }
    }
}
