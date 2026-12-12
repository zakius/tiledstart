// Modified by zakius for Tiled Start, 2026-12-11.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

Page {
  id: root
  previous: "NewTile"
  next: "JumpIn"

  Kirigami.Heading {
    Layout.fillWidth: true
    Layout.margins: Kirigami.Units.largeSpacing
    horizontalAlignment: Qt.AlignHCenter
    text: "Custom Tiles"
  }

  PlasmaComponents.Label {
    Layout.margins: Kirigami.Units.largeSpacing
    Layout.fillWidth: true
    Layout.maximumWidth: Kirigami.Units.gridUnit * 28
    Layout.alignment: Qt.AlignHCenter
    horizontalAlignment: Qt.AlignHCenter
    onLinkActivated: function (link) { Qt.openUrlExternally(link) }
    text: "Selecting <b>Download Tiles</b> will open the <a href='https://kavinunethsara.github.io/tiledwidgets/store'>Tile Store website</a> where you can download custom tiles. After downloading, you can use <b>Install from File</b> to install the tile. Tiles are shared with Tiled Screen and Tiled Launcher, if you have them installed."
    wrapMode: Text.WordWrap
  }

  PlasmaComponents.Label {
    Layout.margins: Kirigami.Units.largeSpacing
    Layout.fillWidth: true
    Layout.maximumWidth: Kirigami.Units.gridUnit * 28
    Layout.alignment: Qt.AlignHCenter
    horizontalAlignment: Qt.AlignHCenter
    onLinkActivated: function (link) { Qt.openUrlExternally(link) }
    text: "You can even create your own tiles. Tiles can do anything a Plasma widget can. How to write one is documented on the <a href='https://kavinunethsara.github.io/tiledwidgets/docs'>TiledWidgets website</a>."
    wrapMode: Text.WordWrap
  }
}
