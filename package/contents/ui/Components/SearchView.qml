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
        if (!root.query && root.shown.length === 0)
            write(root.apps.slice(0, 60))
    }

    // The English name is skipped where it is the shown name, as in an
    // English session, where it otherwise doubled the work per keystroke.
    function nameScore(entry, query) {
        const name = Match.fuzzy(query, entry.name)
        if (name >= 100 || !entry.english || entry.english === entry.name)
            return name
        return Math.max(name, Match.fuzzy(query, entry.english))
    }

    // Entries with a score above 0, best first. One loop, without the
    // per-entry closures and arrays a map/filter chain makes per keystroke.
    function ranked(hits) {
        hits.sort((a, b) => b.score - a.score || a.entry.order - b.entry.order)
        const entries = new Array(hits.length)
        for (let i = 0; i < hits.length; i++)
            entries[i] = hits[i].entry
        return entries
    }

    function search() {
        const query = Match.fold(root.query.trim())
        if (query === "") {
            if (root.query.length > 0)
                write([])
            root.shownQuery = ""
            return
        }
        const named = []
        const described = []
        for (const entry of root.apps) {
            const score = nameScore(entry, query)
            if (score > 0) {
                named.push({ entry: entry, score: score })
                continue
            }
            let about = 0
            for (const text of entry.about) {
                const s = Match.exact(query, text)
                if (s > about)
                    about = s
            }
            if (about > 0)
                described.push({ entry: entry, score: about })
        }
        const best = ranked(named)
        const other = ranked(described)
        const matchedSettings = []
        if (root.showSettings) {
            for (const entry of root.settings) {
                const score = nameScore(entry, query)
                if (score > 0)
                    matchedSettings.push({ entry: entry, score: score })
            }
        }
        const settings = ranked(matchedSettings)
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
            if (!entry || entry.kind)
                return false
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
            return JSON.parse(Plasmoid.configuration.tiles).map(tile => tile.metadata?.icon).filter(icon => typeof icon === "string" && icon !== "")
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
    // Only the icons a row can show: those of the listed apps, and of the
    // settings pages while search shows them. The index also names the
    // icons of hidden entries, most of the .desktop files.
    property bool preloadIcons: false
    Repeater {
        model: root.preloadIcons ? [...new Set(root.apps.map(app => app.iconFile)
            .concat(root.showSettings ? root.settings.map(s => s.iconFile) : []))].filter(f => f) : []
        delegate: Image {
            required property string modelData
            visible: false
            asynchronous: true
            source: "file://" + modelData
            sourceSize: Qt.size(Kirigami.Units.gridUnit * 2, Kirigami.Units.gridUnit * 2)
        }
    }

    Text {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: Kirigami.Units.largeSpacing
        visible: root.query.length > 0 && root.shown.length === 0
        text: i18n("No matches")
        color: Kirigami.Theme.textColor
    }

    AppView {
        id: results
        anchors.fill: parent
        model: resultList
        sourceModel: launcher
        skip: index => root.shown[index] !== undefined && root.shown[index].kind === "heading"
        onExitUp: root.exitUp()
        onExitRight: root.exitRight()
        onAddTile: metadata => root.addTile(metadata)
        onToggle: root.toggle()
    }
}
