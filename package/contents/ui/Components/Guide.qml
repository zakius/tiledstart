// Modified by zakius for Tiled Start, 2026-12-23.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import "Tile" as Tile

// The tutorial shown on the first run.
Item {
  id: guide
  required property var launcher
  property int page: 0
  readonly property var pages: [welcome, addTile, editTile, newTile, getNew, jumpIn]

  component Title: Kirigami.Heading {
    Layout.fillWidth: true
    Layout.margins: Kirigami.Units.largeSpacing
    horizontalAlignment: Qt.AlignHCenter
  }
  component Paragraph: PlasmaComponents.Label {
    Layout.margins: Kirigami.Units.largeSpacing
    Layout.fillWidth: true
    Layout.maximumWidth: Kirigami.Units.gridUnit * 28
    Layout.alignment: Qt.AlignHCenter
    horizontalAlignment: Qt.AlignHCenter
    onLinkActivated: link => Qt.openUrlExternally(link)
    wrapMode: Text.WordWrap
  }
  component GridPage: ColumnLayout {
    property alias title: title.text
    property alias text: text.text
    Title { id: title }
    Paragraph {
      id: text
      Layout.maximumWidth: Infinity
    }
    Item {
      Layout.fillHeight: true
      Layout.fillWidth: true

      Tile.Grid {
        property var appsView: guide.launcher
      }
    }
  }

  Component {
    id: welcome
    ColumnLayout {
      Kirigami.Icon {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredHeight: Kirigami.Units.gridUnit * 6
        Layout.preferredWidth: Layout.preferredHeight
        source: "start-here-kde-plasma"
      }
      Title {
        Layout.margins: 0
        font.pixelSize: Kirigami.Units.gridUnit
        text: "Welcome to"
      }
      Title {
        Layout.margins: 0
        font.pixelSize: Kirigami.Units.gridUnit * 2
        text: "Tiled Start"
      }
      Title {
        Layout.margins: Kirigami.Units.gridUnit
        level: 2
        text: "A full-screen, Windows 10 style start menu with tiles"
      }
    }
  }

  Component {
    id: addTile
    ColumnLayout {
      Title { text: "Adding apps as Tiles" }
      Paragraph {
        Layout.maximumWidth: Infinity
        text: "It is as simple as selecting <b>Add to Tiles</b> from the context menu.
          <br>Try it out on the Dolphin icon below"
      }
      AppDelegate {
        Layout.alignment: Qt.AlignHCenter
        itemController: QtObject {
          readonly property real width: Kirigami.Units.gridUnit * 8
          readonly property color textColor: Kirigami.Theme.textColor
          readonly property real fontPointSize: Kirigami.Theme.defaultFont.pointSize
          readonly property var apps: []
        }
        model: ({ display: "Dolphin", decoration: "org.kde.dolphin" })

        Rectangle {
          anchors.fill: parent
          visible: mouseArea.containsMouse
          color: Kirigami.Theme.highlightColor
          opacity: 0.75
          z: -1
        }
        MouseArea {
          id: mouseArea
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.RightButton
          onClicked: contextMenu.popup()
        }
        SquareMenu {
          id: contextMenu
          SquareMenuItem {
            text: "Add to Tiles"
            icon.name: "emblem-favorite-symbolic"
            onClicked: guide.next()
          }
          PlasmaComponents.MenuSeparator {}
          SquareMenuItem {
            text: "Add to Desktop"
            icon.name: "list-add"
          }
        }
      }
    }
  }

  Component {
    id: editTile
    GridPage {
      title: "Editing Tiles"
      text: "You can <b>drag</b> tiles around to place them somewhere else.
          <br><b>Right Click</b> on a tile and select Edit Tile to enter Edit Mode.
          <br>While in Edit Mode, You can quickly switch editing tile by clicking on it."
    }
  }

  Component {
    id: newTile
    GridPage {
      title: "Adding new Tiles"
      text: "<i>Right Click</i>   on an empty space and select <b>Add Tile</b> to create new tiles.
          <br>This will open the <b>Tile Selector</b>, where you can select the type of tile you need.
          <br>Try adding a <b>Volume Slider</b> Tile"
    }
  }

  Component {
    id: getNew
    ColumnLayout {
      Title { text: "Custom Tiles" }
      Paragraph {
        text: "Selecting <b>Download Tiles</b> will open the <a href='https://kavinunethsara.github.io/tiledwidgets/store'>Tile Store website</a> where you can download custom tiles. After downloading, you can use <b>Install from File</b> to install the tile. Tiles are shared with Tiled Screen and Tiled Launcher, if you have them installed."
      }
      Paragraph {
        text: "You can even create your own tiles. Tiles can do anything a Plasma widget can. How to write one is documented on the <a href='https://kavinunethsara.github.io/tiledwidgets/docs'>TiledWidgets website</a>."
      }
    }
  }

  Component {
    id: jumpIn
    ColumnLayout {
      Title { text: "That's it." }
      Paragraph { text: "Click <b>Finish</b> to complete the tutorial. " }
      Title { text: "Tiled Start" }
      Paragraph {
        text: "Tiled Start is built on Tiled Screen and Tiled Launcher by Kavinu Nethsara, from the <a href='https://kavinunethsara.github.io/tiledwidgets'>TiledWidgets</a> collection. For more information, visit <a href='https://github.com/zakius/tiledstart'>github.com/zakius/tiledstart</a>."
      }
    }
  }

  ColumnLayout {
    anchors {
      top: parent.top
      left: parent.left
      right: parent.right
      bottom: toolbar.top
    }

    Loader {
      Layout.fillWidth: true
      Layout.fillHeight: item instanceof GridPage
      sourceComponent: guide.pages[guide.page]
    }
  }

  RowLayout {
    id: toolbar

    anchors {
      left: parent.left
      right: parent.right
      bottom: parent.bottom
    }

    Controls.Button {
      text: "Back"
      visible: guide.page > 0
      onClicked: guide.page--
    }
    Item { Layout.fillWidth: true }
    Controls.Button {
      text: nextButton.visible ? "Skip" : "Finish"
      onClicked: plasmoid.configuration.firstRun = false
    }
    Controls.Button {
      id: nextButton
      text: "Next"
      visible: guide.page < guide.pages.length - 1
      onClicked: guide.next()
    }
  }

  function next() {
    page++
  }
}
