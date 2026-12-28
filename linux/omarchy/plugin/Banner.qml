import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// A device has started to use this computer: said for a few seconds in the corner of the screen, as Echo says it on
// a Mac, with the way to stop it. It takes no keyboard and only its card takes the pointer.
PanelWindow {
  id: root

  // The device that came in, as Echo gives a session: viewer, kind, since. None, and the banner goes.
  property var session: null
  // The last one said: its words stay as the card fades.
  property var said: null
  onSessionChanged: if (session) said = session
  // How far the top and the right edge of the screen are taken up by a bar.
  property real barTop: 0
  property real barRight: 0

  signal stopAsked()

  readonly property bool wanted: session !== null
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
      anchors.right: stop.left
      anchors.rightMargin: 10
      anchors.verticalCenter: parent.verticalCenter
      spacing: 1

      Words {
        width: parent.width
        text: root.said ? root.said.viewer + " is connected" : ""
        weight: Look.semibold
        elide: Text.ElideMiddle
      }
      Words {
        width: parent.width
        text: root.said ? "Controlling this computer · since " + Qt.formatTime(new Date(root.said.since), "hh:mm") : ""
        size: 12
        color: Look.secondary
      }
    }
    CapsuleButton {
      id: stop
      anchors.right: parent.right
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      text: "Stop"
      onClicked: root.stopAsked()
    }
  }
}
