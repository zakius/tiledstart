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

    function classify(delegateModel, wantNameMatch) {
        const items = delegateModel.items
        for (let i = 0; i < items.count; i++) {
            const item = items.get(i)
            item.inShown = root.nameMatches(item.model) === wantNameMatch
        }
    }

    function reclassify() {
        classify(bestModel, true)
        classify(otherModel, false)
    }

    onQueryChanged: reclassify()
    onEnglishNamesChanged: reclassify()

    onActiveFocusChanged: {
        if (activeFocus && !best.activeFocus && !other.activeFocus)
            focusResults()
    }

    // Results arrive after the query changes: keep the cursor on the first
    // result, in the name matches when there are any.
    Connections {
        target: bestModel.shown
        function onCountChanged() {
            if (root.activeFocus)
                root.focusResults()
        }
    }

    function focusResults() {
        if (bestModel.shown.count > 0)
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

    component Results: DelegateModel {
        id: results
        required property bool nameMatch
        required property Item view
        model: root.model
        property alias shown: shownGroup
        groups: DelegateModelGroup { id: shownGroup; name: "shown" }
        filterOnGroup: "shown"
        items.onChanged: root.classify(results, results.nameMatch)
        delegate: AppDelegate {
            itemController: results.view
            itemWidth: results.view.itemWidth
            onToggle: root.toggle()
        }
    }

    Results { id: bestModel; nameMatch: true; view: best }
    Results { id: otherModel; nameMatch: false; view: other }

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
                model: bestModel
                sourceModel: root.model
                visible: bestModel.shown.count > 0
                onExitDown: other.focusFirst()
                onExitRight: root.exitRight()
                onExitUp: root.exitUp()
                onAddTile: metadata => root.addTile(metadata)
                onToggle: root.toggle()
            }

            PlasmaComponents.Label {
                visible: otherModel.shown.count > 0 && bestModel.shown.count > 0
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
                model: otherModel
                sourceModel: root.model
                visible: otherModel.shown.count > 0
                onExitUp: bestModel.shown.count > 0 ? best.focusLast() : root.exitUp()
                onExitRight: root.exitRight()
                onAddTile: metadata => root.addTile(metadata)
                onToggle: root.toggle()
            }
        }
    }
}
