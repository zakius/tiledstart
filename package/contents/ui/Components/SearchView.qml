/*
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQml.Models
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.plasma.plasmoid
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
    property var extras: ({ apps: {}, settings: [], icons: {} })
    // One entry per app row and per settings page, with folded texts.
    property var apps: []
    property var settings: []
    // Storage id to icon file, for the app list too.
    property var iconFiles: ({})
    // Icon name to icon file, for the tiles.
    readonly property var iconPaths: extras.icons || ({})
    property string shownQuery

    onQueryChanged: search()
    onShowSettingsChanged: search()
    onExtrasChanged: rebuild()
    // When apps are installed or removed, Kicker replaces the app list
    // model, and the entries' rows then point at other apps. The index runs
    // again too, for the new apps' icons and keywords.
    onAppsModelChanged: {
        Qt.callLater(rebuild)
        executable.connectSource(indexCommand)
    }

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
        // Alphabetical place, to order equal scores without a slow
        // localeCompare per comparison on each keystroke.
        for (const list of [root.apps, root.settings])
            list.slice().sort((a, b) => a.name.localeCompare(b.name)).forEach((entry, i) => entry.order = i)
        search()
    }

    // Gives the hidden list rows to build ahead of the first search. Called
    // after the menu's first frame, so building them doesn't delay it.
    function buildAhead() {
        if (root.shown.length === 0)
            write(root.apps.slice(0, 60))
    }

    function nameScore(entry, query) {
        return Math.max(Match.fuzzy(query, entry.name), Match.fuzzy(query, entry.english))
    }

    function ranked(entries, score) {
        return entries.map((entry, i) => ({ entry: entry, score: score(entry, i) }))
            .filter(hit => hit.score > 0)
            .sort((a, b) => b.score - a.score || a.entry.order - b.entry.order)
            .map(hit => hit.entry)
    }

    function search() {
        const query = Match.fold(root.query.trim())
        if (query === "")
            return
        const names = root.apps.map(entry => nameScore(entry, query))
        const best = ranked(root.apps, (entry, i) => names[i])
        const other = ranked(root.apps, (entry, i) => names[i] > 0 ? 0
            : Math.max(...entry.about.map(text => Match.exact(query, text))))
        const settings = root.showSettings ? ranked(root.settings, entry => nameScore(entry, query)) : []
        const shown = best
        if (other.length > 0 && best.length > 0)
            shown.push(otherHeading)
        shown.push(...other)
        if (settings.length > 0)
            shown.push(settingsHeading)
        shown.push(...settings)
        write(shown)
        if (root.shownQuery !== query && root.activeFocus)
            results.focusFirst()
        root.shownQuery = query
    }

    readonly property var otherHeading: ({ kind: "heading", display: i18n("Other matches") })
    readonly property var settingsHeading: ({ kind: "heading", display: i18n("Settings") })

    // Entries behind the rows of resultList, for launching.
    property var shown: []

    // Sets only the rows that changed: each set re-runs that row's bindings.
    function write(entries) {
        for (let i = 0; i < entries.length; i++) {
            if (entries[i] === root.shown[i])
                continue
            const entry = entries[i]
            const row = {
                kind: entry.kind || (entry.command ? "setting" : "app"),
                display: entry.display,
                iconFile: entry.iconFile || "",
                favoriteId: entry.favoriteId || "",
                command: entry.command || "",
            }
            if (i < resultList.count)
                resultList.set(i, row)
            else
                resultList.append(row)
        }
        if (resultList.count > entries.length)
            resultList.remove(entries.length, resultList.count - entries.length)
        root.shown = entries
    }

    // The app list row of an entry, found by its id: when apps are installed
    // or removed the rows move, and an entry's stored row then named another
    // app (Courier's started LibreOffice Writer).
    function rowOf(entry) {
        const id = row => String(source.items.get(row).model.favoriteId || "")
        if (entry.row < source.items.count && id(entry.row) === entry.favoriteId)
            return entry.row
        for (let i = 0; i < source.items.count; i++) {
            if (id(i) === entry.favoriteId)
                return i
        }
        return -1
    }

    // One list for every group, so the view builds only the rows on screen.
    ListModel { id: resultList }

    // Stands in for a source model in the view: its rows are resultList's.
    QtObject {
        id: launcher
        function trigger(index, actionId, argument) {
            const entry = root.shown[index]
            if (entry.command) {
                executable.connectSource(entry.command)
                return true
            }
            const row = root.rowOf(entry)
            return row >= 0 && root.appsModel.trigger(row, actionId, argument)
        }
        function actionsFor(index) {
            const entry = root.shown[index]
            if (!entry || entry.kind || entry.command)
                return null
            const row = root.rowOf(entry)
            if (row < 0)
                return null
            const m = source.items.get(row).model
            return m.hasActionList ? m.actionList : null
        }
        function decorationFor(index) {
            const entry = root.shown[index]
            return entry && entry.decoration || ""
        }
    }

    function focusResults() {
        results.focusFirst()
    }

    onActiveFocusChanged: {
        if (activeFocus && !results.activeFocus)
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

    // The icons of the menu's own buttons and of the tiles, which also load
    // from files. A tile's icon need not belong to any app.
    readonly property var buttonIcons: ["view-list-details-symbolic", "lock", "system-shutdown"]
    readonly property var tileIcons: {
        try {
            return JSON.parse(Plasmoid.configuration.tiles).map(tile => JSON.parse(tile.metadata).icon).filter(icon => typeof icon === "string" && icon !== "")
        } catch (e) {
            return []
        }
    }
    function shellQuote(text) {
        return "'" + text.replace(/'/g, "'\\''") + "'"
    }
    readonly property string indexCommand: "python3 " + shellQuote(Qt.resolvedUrl("scripts/searchIndex.py").toString().replace("file://", "")) + " " + [...new Set(buttonIcons.concat(tileIcons))].map(shellQuote).join(" ")
    onIndexCommandChanged: executable.connectSource(indexCommand)
    Component.onCompleted: executable.connectSource(indexCommand)

    // While true, every app icon is loaded off the main thread and held in
    // the pixmap cache, so result rows show theirs at once. The menu holds
    // them only while open: kept, they cost about 13 MB.
    property bool preloadIcons: false
    Repeater {
        model: root.preloadIcons ? [...new Set(Object.values(root.iconFiles).concat(root.settings.map(s => s.iconFile)))].filter(f => f) : []
        delegate: Image {
            required property string modelData
            visible: false
            asynchronous: true
            source: "file://" + modelData
            sourceSize: Qt.size(Kirigami.Units.gridUnit * 2, Kirigami.Units.gridUnit * 2)
        }
    }

    AppView {
        id: results
        anchors.fill: parent
        listMode: root.listMode
        model: resultList
        sourceModel: launcher
        skip: index => root.shown[index] !== undefined && root.shown[index].kind === "heading"
        onExitUp: root.exitUp()
        onExitRight: root.exitRight()
        onAddTile: metadata => root.addTile(metadata)
        onToggle: root.toggle()
    }
}
