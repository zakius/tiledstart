/*
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Controls as Controls
import QtQml.Models
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as Plasma5Support
import "scripts/match.js" as Match

// Searches the menu's own app list in place, on every keystroke. KRunner,
// which this replaced, answered in bursts from worker threads, so results
// flickered through partial lists.
// Groups: apps whose shown or English name matches, apps that match on
// their description or keywords, then settings pages.
FocusScope {
    id: root

    // The menu's flat list of all apps; results launch through it.
    property var appsModel
    property string query
    property bool showSettings: true

    property bool listMode: false

    signal addTile(metadata: variant)
    signal toggle
    signal exitUp
    signal exitRight

    // From scripts/searchIndex.py.
    property var extras: ({ apps: {}, settings: [] })
    // One entry per app row and per settings page, with folded texts.
    property var apps: []
    property var settings: []
    // Storage id to icon file, for the app list too.
    property var iconFiles: ({})
    property string shownQuery

    onQueryChanged: search()
    onShowSettingsChanged: search()
    onExtrasChanged: rebuild()

    DelegateModel {
        id: source
        model: root.appsModel
        items.onChanged: Qt.callLater(root.rebuild)
    }

    function rebuild() {
        const apps = []
        for (let i = 0; i < source.items.count; i++) {
            const m = source.items.get(i).model
            const id = String(m.favoriteId || "").replace("applications:", "")
            const extra = root.extras.apps[id] || ["", "", "", "", ""]
            apps.push({
                row: i,
                display: m.display,
                decoration: m.decoration,
                favoriteId: String(m.favoriteId || ""),
                iconFile: extra[4],
                name: Match.fold(m.display),
                english: Match.fold(extra[0]),
                about: [extra[1], extra[2], extra[3], m.description].map(Match.fold),
            })
        }
        root.apps = apps
        const files = {}
        for (const [id, extra] of Object.entries(root.extras.apps))
            files[id] = extra[4]
        root.iconFiles = files
        root.settings = root.extras.settings.map((s, i) => ({
            row: i,
            display: s[1],
            decoration: "",
            iconFile: s[3],
            command: s[4],
            name: Match.fold(s[1]),
            english: Match.fold(s[2]),
        }))
        search()
    }

    function nameScore(entry, query) {
        return Math.max(Match.fuzzy(query, entry.name), Match.fuzzy(query, entry.english))
    }

    function ranked(entries, score) {
        return entries.map(entry => ({ entry: entry, score: score(entry) }))
            .filter(hit => hit.score > 0)
            .sort((a, b) => b.score - a.score || a.entry.name.localeCompare(b.entry.name))
            .map(hit => ({ row: hit.entry.row, display: hit.entry.display, decoration: hit.entry.decoration, iconFile: hit.entry.iconFile,
                favoriteId: hit.entry.favoriteId || "", command: hit.entry.command || "" }))
    }

    function search() {
        const query = Match.fold(root.query.trim())
        if (query === "")
            return
        write(bestList, ranked(root.apps, entry => nameScore(entry, query)))
        write(otherList, ranked(root.apps, entry => nameScore(entry, query) > 0 ? 0
            : Math.max(...entry.about.map(text => Match.exact(query, text)))))
        write(settingsList, root.showSettings ? ranked(root.settings, entry => nameScore(entry, query)) : [])
        if (root.shownQuery !== query && root.activeFocus)
            focusResults()
        root.shownQuery = query
    }

    // Writes over existing rows so their delegates and icons stay.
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

    ListModel { id: bestList; dynamicRoles: true }
    ListModel { id: otherList; dynamicRoles: true }
    ListModel { id: settingsList; dynamicRoles: true }

    // Stand in for the source models in the views, whose rows carry the
    // source row as a role.
    QtObject {
        id: appLauncher
        function trigger(row, actionId, argument) {
            return root.appsModel.trigger(row, actionId, argument)
        }
        function actionsFor(row) {
            const m = source.items.get(row).model
            return m.hasActionList ? m.actionList : null
        }
    }
    QtObject {
        id: settingsLauncher
        function trigger(row, actionId, argument) {
            executable.connectSource(root.settings[row].command)
            return true
        }
        function actionsFor(row) {
            return null
        }
    }

    readonly property var views: [best, other, settingsView]

    function focusResults() {
        const first = views.find(view => view.visible)
        if (first)
            first.focusFirst()
    }

    // Up and Down past the end of one group move into the next shown one.
    function step(from, down) {
        const shown = views.filter(view => view.visible || view === from)
        const next = shown[shown.indexOf(from) + (down ? 1 : -1)]
        if (next)
            down ? next.focusFirst() : next.focusLast()
        else if (!down)
            root.exitUp()
    }

    onActiveFocusChanged: {
        if (activeFocus && !views.some(view => view.activeFocus))
            focusResults()
    }

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: function(source, data) {
            disconnectSource(source)
            if (source !== indexCommand)
                return
            try {
                root.extras = JSON.parse(data.stdout)
            } catch (e) {
                console.warn("searchIndex.py:", data.stderr)
            }
        }
    }

    readonly property string indexCommand: "python3 '" + Qt.resolvedUrl("scripts/searchIndex.py").toString().replace("file://", "") + "'"
    Component.onCompleted: executable.connectSource(indexCommand)

    // Loads every icon once, off the main thread, and holds it in the pixmap
    // cache so result rows show theirs at once.
    Repeater {
        model: [...new Set(Object.values(root.iconFiles).concat(root.settings.map(s => s.iconFile)))].filter(f => f)
        delegate: Image {
            required property string modelData
            visible: false
            asynchronous: true
            source: "file://" + modelData
            sourceSize: Qt.size(Kirigami.Units.gridUnit * 2, Kirigami.Units.gridUnit * 2)
        }
    }

    component Heading: PlasmaComponents.Label {
        opacity: 0.7
        leftPadding: Kirigami.Units.largeSpacing
        topPadding: Kirigami.Units.largeSpacing * 2
        bottomPadding: Kirigami.Units.largeSpacing
    }

    component Results: AppView {
        id: results
        width: parent.width
        height: implicitHeight
        fitContent: true
        listMode: root.listMode
        visible: model.count > 0
        onExitDown: root.step(results, true)
        onExitUp: root.step(results, false)
        onExitRight: root.exitRight()
        onAddTile: metadata => root.addTile(metadata)
        onToggle: root.toggle()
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

            Results { id: best; model: bestList; sourceModel: appLauncher }

            Heading {
                visible: other.visible && best.visible
                text: i18n("Other matches")
            }
            Results { id: other; model: otherList; sourceModel: appLauncher }

            Heading {
                visible: settingsView.visible
                text: i18n("Settings")
            }
            Results { id: settingsView; model: settingsList; sourceModel: settingsLauncher }
        }
    }
}
