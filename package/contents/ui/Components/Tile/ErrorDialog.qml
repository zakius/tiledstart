// Modified by zakius for Tiled Start, 2026-12-11.
import QtQuick
import org.kde.kirigami as Kirigami
import QtQuick.Controls as Controls
import org.kde.kquickcontrolsaddons as KQuickControlsAddons

Kirigami.Dialog {
  id: root
  // Square, as everything in the menu that isn't round.
  Component.onCompleted: background.radius = 0
  property string error
  padding: Kirigami.Units.largeSpacing
  standardButtons: Kirigami.Dialog.NoButton
  showCloseButton: true

  title: "Error"

  Controls.Label {
    text: root.error
  }

  customFooterActions: Kirigami.Action {
    text: "Copy"
    icon.name: "clipboard"
    onTriggered: {
      clipboard.content = root.error
    }
  }

  KQuickControlsAddons.Clipboard {
    id: clipboard
  }
}
