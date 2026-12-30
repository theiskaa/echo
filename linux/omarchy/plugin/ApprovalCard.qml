import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// A device's asking, over everything on the screen, as Echo puts it on a Mac: a card under the top of the screen,
// in the middle. It takes no keyboard, so what the person is typing stays where it was going and no key meant for
// something else answers; only a press of its buttons does.
PanelWindow {
  id: root

  // The asking, as Echo gives it, or the one nobody answered in time.
  property var request: null
  property var lapsed: null
  // Why Echo didn't take the last answer, or empty.
  property string problem: ""
  readonly property bool wanted: request !== null || lapsed !== null

  // Whether Allow is taken yet: not in the question's first moment.
  readonly property bool armed: question.armed

  signal answered(int id, bool allow)
  signal stopAsked()

  // The answers, as the buttons give them.
  function allow() { question.allow() }
  function deny() { question.deny() }

  // Clear room round the card, for its shadow.
  readonly property int room: 24

  visible: wanted || card.opacity > 0
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  anchors.top: true
  margins.top: 56 - room
  implicitWidth: card.width + room * 2
  implicitHeight: card.height + room * 2

  WlrLayershell.namespace: "echo-approval"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  // Only the card takes the pointer: the room round it lets a click through.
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
    y: root.room
    width: 320
    height: question.height + 24 + 20
    radius: 30
    color: Look.floating
    border.width: 1
    border.color: Look.floatingStroke
    border.pixelAligned: false
    opacity: root.wanted ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: root.wanted ? 150 : 100 } }

    Approval {
      id: question
      x: 16
      y: 24
      width: parent.width - 32
      request: root.request
      lapsed: root.lapsed
      problem: root.problem
      onAnswered: function(id, allow) { root.answered(id, allow) }
      onStopAsked: root.stopAsked()
    }
  }
}
