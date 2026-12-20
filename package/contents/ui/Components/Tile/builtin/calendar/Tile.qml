/*
 SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 SPDX-License-Identifier: LGPL-2.1-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support 2.0 as P5Support

Item {
    id: root
    anchors.fill: parent
    anchors.margins: Kirigami.Units.smallSpacing

    required property var metadata
    // Item, not Tile: in this folder Tile names this file itself.
    required property Item container

    // The menu's content stays visible while its window is hidden.
    readonly property bool menuOpen: Window.window !== null && Window.window.visible
    onMenuOpenChanged: if (menuOpen) setToday(new Date())

    property date today: new Date()
    // Every day cell depends on today, so the minute ticks leave it alone
    // until the date changes.
    function setToday(now) {
        if (now.toDateString() !== today.toDateString())
            today = now
    }

    P5Support.DataSource {
        engine: "time"
        connectedSources: root.menuOpen ? ["Local"] : []
        interval: 60000
        intervalAlignment: P5Support.Types.AlignToMinute
        onNewData: (source, data) => root.setToday(data["DateTime"])
    }

    Rectangle {
        id: background
        anchors.fill: parent

        color: root.metadata.showBackground ? Kirigami.Theme.backgroundColor : "transparent"

        border.width: root.metadata.borderWidth
        border.color: root.metadata.useCustomBorder ? root.metadata.borderColor : Kirigami.Theme.textColor
    }

    // A month grid of our own rather than Plasma's MonthView, whose three
    // swipeable pages of days, months and decades built about 200 delegates
    // on the menu's first open. Every cell is placed by hand, so the grid is
    // built with the tile and needs no layout pass.
    Item {
        id: month
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing + background.border.width

        readonly property date today: root.today
        readonly property color textColor: root.metadata.borderColor
        // Read once for all day cells, see Grid's textColor.
        readonly property color highlightColor: Kirigami.Theme.highlightColor
        readonly property color highlightedTextColor: Kirigami.Theme.highlightedTextColor
        readonly property int firstDayOfWeek: Qt.locale().firstDayOfWeek
        readonly property int columns: root.metadata.showWeeks ? 8 : 7
        // The month's name, the weekday names, then six weeks.
        readonly property real cellWidth: width / columns
        readonly property real cellHeight: height / 8
        readonly property real fontSize: Math.max(8, Math.min(cellWidth, cellHeight) * 0.45)

        // The first day shown: the start of the week the month starts in.
        readonly property date firstShown: {
            const first = new Date(today.getFullYear(), today.getMonth(), 1)
            const back = (first.getDay() - firstDayOfWeek + 7) % 7
            return new Date(today.getFullYear(), today.getMonth(), 1 - back)
        }

        function dayAt(index) {
            return new Date(firstShown.getFullYear(), firstShown.getMonth(), firstShown.getDate() + index)
        }

        // ISO 8601 week number of the week holding date.
        function isoWeek(date) {
            const thursday = new Date(date.getFullYear(), date.getMonth(), date.getDate() + 3 - (date.getDay() + 6) % 7)
            const firstThursday = new Date(thursday.getFullYear(), 0, 4)
            return 1 + Math.round(((thursday - firstThursday) / 86400000 - 3 + (firstThursday.getDay() + 6) % 7) / 7)
        }

        Text {
            width: month.width
            height: month.cellHeight
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: Qt.locale().standaloneMonthName(month.today.getMonth()) + " " + month.today.getFullYear()
            color: month.textColor
            font.pixelSize: month.fontSize
            font.bold: true
        }

        Repeater {
            model: 7
            Text {
                required property int index
                x: (index + month.columns - 7) * month.cellWidth
                y: month.cellHeight
                width: month.cellWidth
                height: month.cellHeight
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: Qt.locale().dayName((month.firstDayOfWeek + index) % 7, Locale.ShortFormat)
                color: month.textColor
                opacity: 0.7
                font.pixelSize: month.fontSize
            }
        }

        Repeater {
            model: root.metadata.showWeeks ? 6 : 0
            Text {
                required property int index
                y: (index + 2) * month.cellHeight
                width: month.cellWidth
                height: month.cellHeight
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: month.isoWeek(month.dayAt(index * 7 + 3))
                color: month.textColor
                opacity: 0.5
                font.pixelSize: month.fontSize
            }
        }

        Repeater {
            model: 42
            Item {
                id: cell
                required property int index
                readonly property date date: month.dayAt(index)
                readonly property bool isToday: date.toDateString() === month.today.toDateString()
                x: (index % 7 + month.columns - 7) * month.cellWidth
                y: (Math.floor(index / 7) + 2) * month.cellHeight
                width: month.cellWidth
                height: month.cellHeight

                Rectangle {
                    visible: cell.isToday
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height) * 0.9
                    height: width
                    radius: width / 2
                    color: month.highlightColor
                }
                Text {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: cell.date.getDate()
                    color: cell.isToday ? month.highlightedTextColor : month.textColor
                    opacity: cell.date.getMonth() === month.today.getMonth() ? 1 : 0.4
                    font.pixelSize: month.fontSize
                }
            }
        }
    }
}
