// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: root
    required property var metadata
    required property Item container
    anchors.fill: parent
    anchors.margins: Kirigami.Units.smallSpacing
    color: metadata.showBackground ? Kirigami.Theme.backgroundColor : "transparent"
    property date now: new Date()
    readonly property bool active: visible && Window.window && Window.window.visible
    readonly property int period: metadata.showSeconds ? 1000 : 60000

    // Wake at the next second or minute boundary, only while Start is open.
    function refresh() {
        tick.stop()
        if (active) {
            now = new Date()
            tick.interval = period - now.getTime() % period
            tick.start()
        }
    }
    Timer {
        id: tick
        onTriggered: root.refresh()
    }
    onActiveChanged: refresh()
    onPeriodChanged: refresh()
    Component.onCompleted: refresh()

    Text {
        anchors.top: parent.top
        width: parent.width
        height: parent.height - dateLabel.height
        color: root.Kirigami.Theme.textColor
        font.pixelSize: Math.max(1, height * 0.8)
        fontSizeMode: Text.Fit
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: Qt.formatTime(root.now, "hh:mm" + (root.metadata.showSeconds ? ":ss" : "")
                            + (root.metadata.use24Hour ? "" : " AP"))
    }

    Text {
        id: dateLabel
        anchors.bottom: parent.bottom
        width: parent.width
        height: visible ? parent.height * 0.32 : 0
        visible: root.metadata.showDate
        color: root.Kirigami.Theme.textColor
        font.pixelSize: Math.max(1, height * 0.8)
        fontSizeMode: Text.Fit
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: root.now.toLocaleDateString(Qt.locale(), Locale.ShortFormat)
    }
}
