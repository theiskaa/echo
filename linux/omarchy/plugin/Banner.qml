import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// A device has started to use this computer, or files it sent are here, or it took some, or it asks to hear this
// computer and may not: said for a few seconds in the corner of the screen, as Echo says it on a Mac, with the way to
// stop it. It takes no keyboard and only its card takes the pointer.
PanelWindow {
  id: root

  // The device that came in, as Echo gives a session: viewer, kind, since.
  property var session: null
  // The files that came or went, as Echo gives them: viewer, name, count, how. They are said before the device.
  property var landed: null
  // The device that may not hear this computer: viewer, unheard. With none of the three, the banner goes.
  property var unheard: null
  // Whether there is a session to stop.
  property bool stops: false
  // The last one said: its words stay as the card fades.
  property var said: null
  readonly property var saying: landed ?? unheard ?? session
  onSayingChanged: if (saying) said = saying
  readonly property bool saysFiles: said !== null && said.count !== undefined
  readonly property bool saysUnheard: said !== null && said.unheard === true
  // How far the top and the right edge of the screen are taken up by a bar.
  property real barTop: 0
  property real barRight: 0

  signal stopAsked()

  readonly property bool wanted: saying !== null
  // Clear room round the card, for its shadow: no more at the right than the screen has.
  readonly property int room: 24
  readonly property int inset: 12

  visible: wanted || card.opacity > 0
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  anchors.top: true
  anchors.right: true
  margins.top: Math.max(0, barTop + inset - room)
  margins.right: barRight
  implicitWidth: card.width + room + inset
  implicitHeight: card.height + room * 2

  WlrLayershell.namespace: "echo-banner"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  mask: Region { item: card }

  RectangularShadow {
    anchors.fill: card
    opacity: card.opacity
    radius: card.radius
    blur: 28
    spread: 0
    offset: Qt.vector2d(0, 8)
    color: Look.shadow
  }

  Rectangle {
    id: card
    x: root.room
    y: Math.min(root.room, root.barTop + root.inset)
    width: 356
    height: 60
    radius: 20
    color: Look.floating
    border.width: 1
    border.color: Look.floatingStroke
    border.pixelAligned: false
    opacity: root.wanted ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: root.wanted ? 200 : 150 } }

    // Echo's icon: its mark on a light tile.
    Rectangle {
      id: tile
      x: 12
      anchors.verticalCenter: parent.verticalCenter
      width: 36
      height: 36
      radius: 8.5
      gradient: Gradient {
        GradientStop { position: 0; color: "#ffffff" }
        GradientStop { position: 1; color: "#e9e9ee" }
      }
      EchoMark {
        anchors.centerIn: parent
        markHeight: 15
        color: Look.ink
      }
    }
    Column {
      anchors.left: tile.right
      anchors.leftMargin: 10
      anchors.right: stop.visible ? stop.left : parent.right
      anchors.rightMargin: stop.visible ? 10 : 16
      anchors.verticalCenter: parent.verticalCenter
      spacing: 1

      Words {
        width: parent.width
        text: !root.said ? "" : root.saysUnheard ? root.said.viewer + " asks to hear this computer"
          : !root.saysFiles ? root.said.viewer + " is connected"
          : (root.said.count === 1 ? root.said.name : root.said.count + " items")
            + (root.said.how !== "taken" ? " arrived" : root.said.count === 1 ? " was sent" : " were sent")
        weight: Look.semibold
        elide: Text.ElideMiddle
      }
      Words {
        width: parent.width
        text: !root.said ? "" : root.saysFiles ? (root.said.how === "taken" ? "To " + root.said.viewer
            : root.said.how === "pasted" ? "Pasted from " + root.said.viewer
            : root.said.how === "dropped" ? "Dropped by " + root.said.viewer
            : "From " + root.said.viewer + " · saved in Downloads/Echo")
          : root.saysUnheard ? "Disconnect it, then turn on Sound in Settings"
          : "Controlling this computer · since " + Qt.formatTime(new Date(root.said.since), "hh:mm")
        elide: Text.ElideMiddle
        size: 12
        color: Look.secondary
      }
    }
    CapsuleButton {
      id: stop
      visible: !root.saysUnheard && (root.stops || !root.saysFiles)
      anchors.right: parent.right
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      text: "Stop"
      onClicked: root.stopAsked()
    }
  }
}
