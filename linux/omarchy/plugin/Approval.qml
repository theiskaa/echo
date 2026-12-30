import QtQuick

// The question a device's asking puts to the person at this computer: let it in, or don't. Nothing answers it but
// a press of one of its buttons, and Allow not before the question has been on show a moment. It only says what
// was pressed: whoever shows it tells Echo.
Column {
  id: root

  // The asking, as the host gives it: id, viewer, kind, code, until, blocked.
  property var request: null
  // The asking nobody answered in time, as the host gives it: viewer, kind. It is said in the question's place.
  property var lapsed: null
  // Why Echo didn't take the last answer, said in place of what a yes means.
  property string problem: ""
  // The last form of either: the words stay as the card fades.
  property var asked: null
  property bool over: false
  property bool armed: false
  property real now: Date.now()

  readonly property int asking: request ? request.id : 0
  readonly property string name: asked ? asked.viewer : ""
  readonly property string code: !over && asked && asked.code ? String(asked.code) : ""
  readonly property string blocked: !over && asked && asked.blocked ? String(asked.blocked) : ""
  readonly property int remaining: asked && !over ? Math.max(0, Math.ceil((asked.until - now) / 1000)) : 0
  readonly property string glyph: !asked ? "phone" : asked.kind === "iphone" ? "phone" : asked.kind === "ipad" ? "tablet" : "laptop"
  readonly property string kindWord: !asked ? "device" : asked.kind === "iphone" ? "iPhone" : asked.kind === "ipad" ? "iPad" : "other computer"

  // The person answered the asking numbered so, with one of the buttons here.
  signal answered(int id, bool allow)
  // The person asked for the device in the way to be stopped.
  signal stopAsked()

  function allow() {
    if (!armed || !request || request.blocked) return
    answered(request.id, true)
  }
  function deny() {
    if (!request) return
    answered(request.id, false)
  }

  function follow() {
    if (request) {
      asked = request
      over = false
    } else if (lapsed) {
      asked = lapsed
      over = true
    }
  }
  onRequestChanged: follow()
  onLapsedChanged: follow()
  function arm() {
    armed = false
    if (asking !== 0) arming.restart()
  }
  onAskingChanged: arm()
  // Allow comes up where Stop was: a second press meant for Stop isn't a yes. Echo takes none for half a second after a
  // device left (`LAST_CLICKS` in `host.rs`), so this stays longer than that.
  onBlockedChanged: arm()
  Timer { id: arming; interval: 800; onTriggered: root.armed = true }
  Timer {
    interval: 500
    repeat: true
    running: root.visible && root.request !== null
    triggeredOnStart: true
    onTriggered: root.now = Date.now()
  }

  Icon {
    anchors.horizontalCenter: parent.horizontalCenter
    name: root.glyph
    size: name === "phone" ? 30 : name === "tablet" ? 37 : 72
    color: Look.secondary
    weight: 1.6
    soft: 0
  }
  Item { width: 1; height: 12 }
  Words {
    width: parent.width
    height: 22
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    text: root.over ? "No answer in time" : "Allow " + root.name + "?"
    size: 17
    weight: Look.semibold
    elide: Text.ElideMiddle
  }
  Item { width: 1; height: 6 }
  Words {
    x: 8
    width: parent.width - 16
    horizontalAlignment: Text.AlignHCenter
    text: root.over ? root.name + " wasn't let in. It can ask again."
      : root.code !== "" ? "It wants to use this computer with Echo. Allow it only if you are expecting it."
      : "It scanned the code on this computer. Allow it only if the " + root.kindWord + " says Click Allow."
    size: 12
    color: Look.secondary
    wrapMode: Text.Wrap
    elide: Text.ElideNone
    lineHeightMode: Text.FixedHeight
    lineHeight: 16
  }

  Item { width: 1; height: 16; visible: box.visible }
  Rectangle {
    id: box
    visible: root.code !== ""
    width: parent.width
    height: 12 + check.height + 4 + 30 + 12
    radius: 12
    color: Look.codeBox

    Words {
      id: check
      x: 12
      y: 12
      width: parent.width - 24
      horizontalAlignment: Text.AlignHCenter
      text: "Check that " + root.name + " shows the same code"
      size: 11
      color: Look.secondary
      wrapMode: Text.Wrap
      elide: Text.ElideNone
    }
    Digits {
      y: check.y + check.height + 4
      height: 30
      anchors.horizontalCenter: parent.horizontalCenter
      code: root.code
      size: 24
    }
  }

  Item { width: 1; height: 12; visible: !root.over }
  Words {
    visible: !root.over
    width: parent.width
    horizontalAlignment: Text.AlignHCenter
    text: root.problem !== "" ? root.problem
      : root.blocked !== "" ? root.blocked + " is using this computer.\nStop it to let this one in."
      : "It will see and control this computer, now and whenever it connects."
    size: 11
    color: Look.secondary
    wrapMode: Text.Wrap
    elide: Text.ElideNone
  }

  Item { width: 1; height: 16; visible: !root.over }
  Row {
    visible: !root.over
    width: parent.width
    spacing: 8

    CapsuleButton {
      width: (parent.width - 8) / 2
      size: "large"
      text: "Don't Allow"
      onClicked: root.deny()
    }
    CapsuleButton {
      visible: root.blocked === ""
      width: (parent.width - 8) / 2
      size: "large"
      kind: "primary"
      text: "Allow"
      enabled: root.armed
      onClicked: root.allow()
    }
    CapsuleButton {
      visible: root.blocked !== ""
      width: (parent.width - 8) / 2
      size: "large"
      // A long name wouldn't fit beside "Don't Allow": the note above says who it is.
      text: root.blocked.length <= 10 ? "Stop " + root.blocked : "Stop It"
      onClicked: root.stopAsked()
    }
  }
  Item { width: 1; height: 12; visible: !root.over }
  Words {
    visible: !root.over
    width: parent.width
    horizontalAlignment: Text.AlignHCenter
    text: "Closes in " + Math.floor(root.remaining / 60) + ":" + String(root.remaining % 60).padStart(2, "0")
    size: 11
    color: root.remaining <= 10 ? Look.waiting : Look.secondary
    font.features: { "tnum": 1 }
  }
}
