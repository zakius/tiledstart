/*
 SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import org.kde.kirigami as Kirigami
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
    property var extras: ({ apps: {}, settings: [], shrink: [], digest: "" })
    // One entry per app row and per settings page, with folded texts.
    property var apps: []
    property var settings: []
    // Storage id to icon file, for the app list too.
    property var iconFiles: ({})
    // Icon name to icon file, for the tiles.
    property var iconPaths: ({})
    property string shownQuery

    onQueryChanged: search()
    onShowSettingsChanged: search()
    onExtrasChanged: {
        unwritten = new Set(extras.shrink.map(([, small]) => small))
        iconsToShrink = extras.shrink
        rebuild()
    }
    // [icon file, small copy] pairs, which CompactRepresentation writes and
    // reports to iconShrunk. Emptied after the last one, as each pair holds
    // a decoded image there.
    property var iconsToShrink: []
    property var unwritten: new Set()
    property var smallCopies: ({})

    function iconShrunk(file, small, saved) {
        if (saved)
            smallCopies[file] = small
        // Deferred: the caller is one of the images this destroys.
        if (unwritten.delete(small) && unwritten.size === 0)
            Qt.callLater(useSmallCopies)
    }

    function useSmallCopies() {
        // The index may have asked for more copies since.
        if (unwritten.size > 0)
            return
        iconsToShrink = []
        for (const extra of Object.values(extras.apps))
            extra[2] = smallCopies[extra[2]] || extra[2]
        for (const page of extras.settings)
            page[3] = smallCopies[page[3]] || page[3]
        smallCopies = {}
        rebuild()
    }

    // When apps are installed or removed, Kicker replaces the app list
    // model, and the entries' rows then point at other apps. The index runs
    // again too, for the new apps' icons and keywords. The first model comes
    // at startup, when the index runs anyway.
    property bool hadApps: false
    onAppsModelChanged: {
        Qt.callLater(rebuild)
        if (!appsModel)
            return
        if (hadApps)
            Qt.callLater(runIndex)
        hadApps = true
    }

    // Kicker's roles, from its actionlist.h. Read through data(): a
    // DelegateModel kept an object with every role for each app.
    readonly property int descriptionRole: Qt.UserRole + 1
    readonly property int favoriteIdRole: Qt.UserRole + 3
    readonly property int hasActionListRole: Qt.UserRole + 8
    readonly property int actionListRole: Qt.UserRole + 9

    function rebuild() {
        const apps = []
        const files = {}
        const extras = root.extras
        const model = root.appsModel
        const count = model ? model.count : 0
        for (let i = 0; i < count; i++) {
            const index = model.index(i, 0)
            const display = model.data(index, Qt.DisplayRole)
            const favoriteId = String(model.data(index, favoriteIdRole) || "")
            const id = favoriteId.replace("applications:", "")
            const extra = extras.apps[id] || ["", "\n", ""]
            const name = Match.fold(display)
            const nameLetters = Match.letters(name)
            const description = Match.fold(model.data(index, descriptionRole)) + "\n"
            files[id] = extra[2]
            apps.push({
                row: i,
                display: display,
                decoration: model.data(index, Qt.DecorationRole),
                favoriteId: favoriteId,
                iconFile: extra[2],
                name: name,
                english: extra[0],
                nameLetters: nameLetters,
                englishLetters: extra[0] === name ? nameLetters : Match.letters(extra[0]),
                about: extra[1].includes("\n" + description) ? extra[1] : extra[1] + description,
            })
        }
        root.apps = apps
        root.iconFiles = files
        root.settings = extras.settings.map((s, i) => {
            const nameLetters = Match.letters(s[1])
            return {
                row: i,
                display: s[0],
                decoration: "",
                iconFile: s[3],
                command: s[4],
                name: s[1],
                english: s[2],
                nameLetters: nameLetters,
                englishLetters: s[2] === s[1] ? nameLetters : Match.letters(s[2]),
            }
        })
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
            write(root.apps.slice(0, pageSize))
    }

    // The English name is skipped where it is the shown name, as in an
    // English session, where it otherwise doubled the work per keystroke.
    function nameScore(entry, query, letters) {
        const name = Match.possible(query, letters, entry.nameLetters) ? Match.fuzzy(query, entry.name) : 0
        if (name >= 100 || !entry.english || entry.english === entry.name
                || !Match.possible(query, letters, entry.englishLetters))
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
                show([])
            root.shownQuery = ""
            return
        }
        const letters = Match.letters(query)
        const named = []
        const described = []
        // Indexed loops, over local copies: for...of makes an object per step
        // in Qt's JavaScript engine, a third of each keystroke's work.
        const apps = root.apps
        for (let i = 0; i < apps.length; i++) {
            const entry = apps[i]
            const score = nameScore(entry, query, letters)
            if (score > 0) {
                named.push({ entry: entry, score: score })
                continue
            }
            const about = Match.exactLine(query, entry.about)
            if (about > 0)
                described.push({ entry: entry, score: about })
        }
        const best = ranked(named)
        const other = ranked(described)
        const matchedSettings = []
        if (root.showSettings) {
            const pages = root.settings
            for (let i = 0; i < pages.length; i++) {
                const score = nameScore(pages[i], query, letters)
                if (score > 0)
                    matchedSettings.push({ entry: pages[i], score: score })
            }
        }
        const settings = ranked(matchedSettings)
        const matches = best
        if (other.length > 0 && best.length > 0)
            matches.push(otherHeading)
        matches.push(...other)
        if (settings.length > 0)
            matches.push(settingsHeading)
        matches.push(...settings)
        show(matches)
        if (root.shownQuery !== query && root.activeFocus)
            results.focusFirst()
        root.shownQuery = query
    }

    readonly property var otherHeading: ({ kind: "heading", display: i18n("Other matches") })
    readonly property var settingsHeading: ({ kind: "heading", display: i18n("Settings") })

    // Everything the query found, headings included.
    property var matches: []
    // Entries behind the rows of resultList, for launching: the first part of
    // matches. One letter can match 250 entries, and writing a row for each
    // overran the frame, so further rows follow as the list is scrolled.
    property var shown: []
    readonly property int pageSize: 60

    function show(matches) {
        root.matches = matches
        write(matches.slice(0, pageSize))
    }

    function showMore() {
        if (root.shown.length < root.matches.length)
            write(root.matches.slice(0, root.shown.length + pageSize))
    }

    // Sets only the rows that changed: each set re-runs that row's bindings.
    // New rows go in with one append, which the view handles as one change.
    function write(entries) {
        const added = []
        const shown = root.shown
        for (let i = 0; i < entries.length; i++) {
            if (entries[i] === shown[i])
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
                added.push(row)
        }
        if (added.length > 0)
            resultList.append(added)
        if (resultList.count > entries.length)
            resultList.remove(entries.length, resultList.count - entries.length)
        root.shown = entries
    }

    // The app list row of an entry, found by its id: when apps are installed
    // or removed the rows move, and an entry's stored row then named another
    // app (Courier's started LibreOffice Writer).
    function rowOf(entry) {
        const model = root.appsModel
        const isEntry = row => model.data(model.index(row, 0), favoriteIdRole) === entry.favoriteId
        if (isEntry(entry.row))
            return entry.row
        for (let i = 0; i < model.count; i++) {
            if (isEntry(i))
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
            const model = root.appsModel
            const app = model.index(row, 0)
            return model.data(app, root.hasActionListRole) ? model.data(app, root.actionListRole) : null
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
            if (source !== indexRun)
                return
            indexRun = ""
            let index
            try {
                index = JSON.parse(data.stdout)
            } catch (e) {
                console.warn("searchIndex.py:", data.stderr)
                return
            }
            root.iconPaths = index.icons
            // A run for a tile's new icon mostly finds the same apps, whose
            // entries and rows then stay as they are.
            if (index.digest !== root.extras.digest)
                root.extras = index
        }
    }

    // The icons of the menu's own buttons and of the tiles, which also load
    // from files. A tile's icon need not belong to any app.
    readonly property var buttonIcons: ["view-list-details-symbolic", "lock", "system-shutdown"]
    // What the builtin tiles draw themselves, by the names they use.
    readonly property var builtinTileIcons: [
        "audio-volume-high", "audio-volume-muted", "bluetooth-disabled-symbolic", "bluetooth-symbolic",
        "brightness-high-symbolic", "emblem-music-symbolic", "image-generic", "media-playback-pause",
        "media-playback-start", "media-seek-backward", "media-seek-forward", "network-wireless",
        "network-wireless-offline", "notifications", "notifications-disabled", "redshift-status-off",
        "redshift-status-on", "system-lock-screen-symbolic"]
    // What the Add Tile dialog lists, apart from the icons above.
    readonly property var tileTypeIcons: [
        "application-x-executable", "clock", "image-x-generic", "multimedia-player-symbolic",
        "multimedia-volume-control", "network-bluetooth", "object-group-symbolic", "preferences-system",
        "view-calendar"]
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
    // Sorted, so that rearranging tiles leaves the command as it is.
    readonly property string indexCommand: "python3 " + shellQuote(Qt.resolvedUrl("scripts/searchIndex.py").toString().replace("file://", "")) + " " + [...new Set(buttonIcons.concat(builtinTileIcons, tileTypeIcons, tileIcons))].sort().map(shellQuote).join(" ")
    // The command whose result is awaited, "" for none.
    property string indexRun: ""
    // Always through callLater, which makes one run of several triggers.
    function runIndex() {
        indexRun = indexCommand
        executable.connectSource(indexRun)
    }
    // The index holds every app's icon, so a tile made from an app needs no
    // run. A run under way may still lack the icon, and is replaced.
    function runIndexForNewIcons() {
        if (indexRun !== "" || tileIcons.some(icon => !(icon in iconPaths)))
            runIndex()
    }
    onIndexCommandChanged: Qt.callLater(runIndexForNewIcons)
    Component.onCompleted: Qt.callLater(runIndex)

    // Once true, every app icon is loaded off the main thread and held in
    // the pixmap cache, so result rows show theirs at once. They stay held
    // while the menu is closed: 250 icons of 36x36 pixels take about 1.3 MB,
    // and making the images again cost every open a long frame.
    // Only the icons a row can show: those of the listed apps, and of the
    // settings pages while search shows them. The index also names the
    // icons of hidden entries, most of the .desktop files.
    property bool preloadIcons: false
    // Joined, as a string only counts as changed when an icon did. A new
    // array would remake every image each time the entries are rebuilt.
    readonly property string preloadFiles: !preloadIcons ? "" : [...new Set(root.apps.map(app => app.iconFile)
        .concat(root.showSettings ? root.settings.map(s => s.iconFile) : []))].filter(f => f).join("\n")
    // An asynchronous Loader spreads making the images over several frames.
    Loader {
        active: root.preloadFiles !== ""
        asynchronous: true
        visible: false
        sourceComponent: Item {
            Repeater {
                model: root.preloadFiles.split("\n")
                delegate: Image {
                    required property string modelData
                    asynchronous: true
                    source: "file://" + modelData
                    sourceSize: Qt.size(Kirigami.Units.gridUnit * 2, Kirigami.Units.gridUnit * 2)
                }
            }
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
        onNearEnd: root.showMore()
    }
}
