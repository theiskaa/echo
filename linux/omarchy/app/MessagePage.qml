import QtQuick

// What the card says while a computer is being opened, and after it couldn't be or was closed from there.
Item {
  id: root

  readonly property var visit: Echo.visit
  readonly property string name: visit ? visit.name : ""
  readonly property string phase: Echo.phase
  readonly property string kind: Echo.failure ? Echo.failure.kind : ""
  // The code, in two groups, as its Mac shows it.
  readonly property string digits: Echo.code.length === 6 ? Echo.code.slice(0, 3) + " " + Echo.code.slice(3) : Echo.code
  // What it says now: a title, a body, a badge on the figure, and up to two buttons, the second the default.
  readonly property var says: words()
  // An answer about the code counts only once the code has been on show a moment.
  property bool armed: false

  function words() {
    const n = name
    if (phase === "connecting") {
      return Echo.slow
        ? { title: "Still connecting to " + n, body: "Make sure " + n + " is awake and online." }
        : { title: "Connecting to " + n, body: visit && visit.paired ? "" : "This takes a moment the first time." }
    }
    if (phase === "code") {
      return { title: "Does " + n + " show this code?", body: "Click They Match, then Allow on " + n + "." }
    }
    if (phase === "waiting") return { title: "Waiting for " + n, body: "Someone at " + n + " needs to click Allow." }
    if (phase === "ended") {
      if (kind === "other-account") {
        return {
          title: n + " switched away from your account",
          body: "Echo shares only the account in front. Switch back to yours on " + n + ", then open it again.",
          badge: "ended", glyph: "people", first: "Close", second: "Open Again", does: "again"
        }
      }
      if (kind === "lost") {
        return {
          title: "Lost the connection to " + n, body: "Make sure " + n + " is awake and online.",
          badge: "ended", glyph: "away", first: "Close", second: "Try Again", does: "again"
        }
      }
      return {
        title: n + " ended the session", body: "It was stopped on " + n + ". You can open it again while it's shared.",
        badge: "ended", glyph: "stop", first: "Close", second: "Open Again", does: "again"
      }
    }
    if (phase !== "failed") return { title: "", body: "" }
    if (kind === "unreachable") {
      return {
        title: "Can't reach " + n, body: "Make sure " + n + " is awake, with Echo open and sharing turned on.",
        badge: "ended", glyph: "away", first: "Close", second: "Try Again", does: "again"
      }
    }
    if (kind === "declined" || kind === "ran-out") {
      return {
        title: n + " didn't allow this computer",
        body: "It was turned down, or nobody answered in time. Ask again when someone is at " + n + ".",
        badge: "ended", glyph: "hand", first: "Close", second: "Ask Again", does: "again"
      }
    }
    if (kind === "pair-again") {
      return {
        title: n + " needs to pair again",
        body: "This computer lost its pairing, and " + n + " still has the old one. Remove it there, then try again.",
        help: "On " + n + ": Echo Settings › Devices › " + Echo.here + " › Don't Let It Open This Mac",
        badge: "ended", glyph: "pairing", first: "Close", second: "Try Again", does: "again"
      }
    }
    if (kind === "another-key") {
      return {
        title: "This may not be your " + n,
        body: "It answered with a different key, as it does after Echo is installed again. Pair again only if you know that happened.",
        badge: "waiting", glyph: "mark", first: "Pair Again…", second: "Close", does: "pair"
      }
    }
    if (kind === "codes-differ") {
      return {
        title: "Nothing was shared",
        body: "The codes didn't match, so this computer didn't connect. If they differ again, the computer at that address may not be " + n + ".",
        badge: "ended", glyph: "cross", first: "Try Again", second: "Close", does: "retry"
      }
    }
    return {
      title: "Couldn't open " + n, body: Echo.failure && Echo.failure.text !== "" ? Echo.failure.text : "Something went wrong.",
      badge: "ended", glyph: "cross", first: "Close", second: "Try Again", does: "again"
    }
  }

  // The button on the left, and the default one on the right.
  function first() {
    if (says.does === "pair") Echo.pairAgain()
    else if (says.does === "retry") Echo.openAgain()
    else Echo.dismiss()
  }
  function second() {
    if (says.does === "again") Echo.openAgain()
    else Echo.dismiss()
  }
  // What Return does, and Escape.
  function act() {
    if (phase === "code") {
      if (armed) Echo.answer(true)
    } else if (says.second) {
      second()
    }
  }
  function leave() {
    if (Echo.pending) Echo.cancel()
    else Echo.dismiss()
  }

  onPhaseChanged: {
    armed = false
    if (phase === "code") arming.restart()
  }
  Timer { id: arming; interval: 700; onTriggered: root.armed = true }

  // A note: the figure, the words, the buttons.
  Column {
    visible: root.phase !== "code"
    y: Math.max(16, Math.round(root.height / 2) - 104)
    width: Math.min(380, parent.width - 32)
    anchors.horizontalCenter: parent.horizontalCenter

    Item {
      width: 84
      height: 84
      anchors.horizontalCenter: parent.horizontalCenter

      Rings {
        anchors.centerIn: parent
        visible: root.phase === "connecting"
      }
      DeviceFigure {
        anchors.centerIn: parent
        visible: root.phase !== "connecting"
        small: true
        glyph: root.visit ? root.visit.glyph : "laptop"
        badge: root.says.badge || ""
        badgeGlyph: root.says.glyph || ""
      }
    }
    Item { width: 1; height: 20 }
    Words {
      width: parent.width
      height: 20
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      text: root.says.title
      size: 17
      weight: Look.semibold
      elide: Text.ElideMiddle
    }
    Item { width: 1; height: 6 }
    Balanced {
      visible: text !== ""
      width: parent.width
      limit: parent.width
      text: root.says.body
    }

    // The code is compared: the wait is for someone there.
    Item { width: 1; height: 10; visible: matched.visible }
    Row {
      id: matched
      visible: root.phase === "waiting" && Echo.code !== ""
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 6

      Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: "check"
        size: 11
        color: Look.secondary
        weight: 1.5
      }
      Words {
        height: 16
        verticalAlignment: Text.AlignVCenter
        text: "Code " + root.digits + " matched"
        size: 12
        color: Look.secondary
      }
    }

    Item { width: 1; height: 18; visible: actions.visible }
    Row {
      id: actions
      visible: !!root.says.second
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 8

      CapsuleButton {
        size: "large"
        text: root.says.first || ""
        onClicked: root.first()
      }
      CapsuleButton {
        size: "large"
        kind: "primary"
        text: root.says.second || ""
        onClicked: root.second()
      }
    }

    Item { width: 1; height: 14; visible: help.visible }
    Words {
      id: help
      visible: !!root.says.help
      width: parent.width
      horizontalAlignment: Text.AlignHCenter
      text: root.says.help || ""
      size: 11
      color: Look.secondary
      wrapMode: Text.Wrap
      elide: Text.ElideNone
    }
  }

  // The question about the code.
  Column {
    visible: root.phase === "code"
    y: Math.max(16, Math.round(root.height / 2) - 93)
    width: Math.min(380, parent.width - 32)
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: 20

    Words {
      width: parent.width
      height: 20
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      text: root.says.title
      size: 17
      weight: Look.semibold
      elide: Text.ElideMiddle
    }
    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter
      width: Math.max(221, code.implicitWidth + 48)
      height: 60
      radius: 12
      color: Look.codeBox

      Digits {
        id: code
        anchors.centerIn: parent
        code: Echo.code
      }
    }
    Words {
      width: parent.width
      height: 18
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      text: root.says.body
      color: Look.secondary
    }
    Row {
      id: answers
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 8
      readonly property real each: Math.max(differ.implicitWidth, match.implicitWidth)

      CapsuleButton {
        id: differ
        width: answers.each
        size: "large"
        text: "They Don't Match"
        onClicked: Echo.answer(false)
      }
      CapsuleButton {
        id: match
        width: answers.each
        size: "large"
        kind: "primary"
        text: "They Match"
        enabled: root.armed
        onClicked: if (root.armed) Echo.answer(true)
      }
    }
  }
}
