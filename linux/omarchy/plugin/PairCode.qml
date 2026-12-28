import QtQuick

// What pairs an iPhone or iPad, as Echo's Mac app lays it out: the two devices, the title, a line that says where
// things stand, the code to scan, and under it the way in for a phone that can't scan or the button that gets a
// code going again. It shows what it is told and says what was pressed: whoever shows it talks to Echo.
Column {
  id: root

  // This computer isn't shared, so no code can be made.
  property bool off: false
  // A device is asking to connect: the question is put elsewhere.
  property bool asking: false
  // Why Echo makes no code, in its words.
  property string problem: ""
  // No code was scanned for a while, so Echo stopped making them.
  property bool stopped: false
  // The code's rows, each a string of 1s and 0s; none while there is no code to show.
  property var rows: []
  // The device using this computer, which stands in the way of a code: it can be stopped from here.
  property string blocker: ""
  // The name a phone that can't scan types instead.
  property string address: ""

  readonly property bool ready: !off && !stopped && problem === "" && rows.length > 0
  readonly property bool blocked: blocker !== "" && problem !== ""
  readonly property bool again: !asking && (off || stopped || problem !== "")
  property bool helping: false

  // The person asked for a code again, with the button under where it would be.
  signal againAsked()
  // The person asked for the device in the way to be stopped.
  signal stopAsked()
  signal closeAsked()

  // What Return does here: the button under the code, when there is one.
  function act() {
    if (!again) return
    if (blocked) stopAsked()
    else againAsked()
  }

  onVisibleChanged: helping = false

  Item {
    width: parent.width
    height: 8 + 36

    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      spacing: 14
      Icon {
        anchors.bottom: parent.bottom
        name: "phone"
        size: 21
        color: Look.secondary
        weight: 1.6
        soft: 0
      }
      Icon {
        anchors.bottom: parent.bottom
        name: "tablet"
        size: 28
        color: Look.secondary
        weight: 1.6
        soft: 0
      }
    }
  }
  Item { width: 1; height: 14 }
  Words {
    width: parent.width
    height: 22
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    text: "Pair iPhone or iPad"
    size: 17
    weight: Look.semibold
  }
  Item { width: 1; height: 8 }
  Words {
    width: parent.width
    horizontalAlignment: Text.AlignHCenter
    text: root.off ? "Turn on Share this computer to pair."
      : root.asking ? "A device is asking to connect."
      : root.problem !== "" ? root.problem
      : root.stopped ? "This code has stopped."
      : root.ready ? "Scan this code with Echo on your iPhone or iPad."
      : "Getting the code ready…"
    size: 12
    color: Look.secondary
    wrapMode: Text.Wrap
    elide: Text.ElideNone
    lineHeightMode: Text.FixedHeight
    lineHeight: 16
  }
  Item { width: 1; height: 15 }
  CodeTile {
    anchors.horizontalCenter: parent.horizontalCenter
    rows: root.ready ? root.rows : []
    busy: !root.ready && !root.off && !root.stopped && root.problem === "" && !root.asking
  }

  Item { width: 1; height: 16 }
  // Under the code: the way in for a phone that can't scan, or the button that makes a new one.
  Item {
    width: parent.width
    height: Math.max(28, cant.visible ? cant.height : 0, help.visible ? help.height : 0)

    Words {
      id: cant
      visible: !button.visible && !root.helping
      anchors.centerIn: parent
      text: "Can't scan?"
      size: 12
      color: Look.accent
      opacity: wondering.pressed ? 0.6 : 1
      MouseArea {
        id: wondering
        anchors.fill: parent
        anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        onClicked: root.helping = true
      }
    }
    Words {
      id: help
      visible: !button.visible && root.helping
      width: parent.width
      anchors.verticalCenter: parent.verticalCenter
      horizontalAlignment: Text.AlignHCenter
      text: "Pair from Echo's list on your iPhone or iPad, or type this computer's "
        + (root.address !== "" ? "name there: " + root.address : "Tailscale name.")
      size: 12
      color: Look.secondary
      wrapMode: Text.Wrap
      elide: Text.ElideNone
      lineHeightMode: Text.FixedHeight
      lineHeight: 16
    }
    CapsuleButton {
      id: button
      visible: root.again
      width: parent.width
      size: "large"
      kind: "primary"
      // A long name wouldn't fit: the line above says who it is.
      text: root.off ? "Turn On"
        : root.blocked ? (root.blocker.length <= 18 ? "Stop " + root.blocker : "Stop It")
        : root.stopped ? "Show a New Code" : "Try Again"
      onClicked: root.act()
    }
  }
  Item { width: 1; height: 8 }
  CapsuleButton {
    width: parent.width
    size: "large"
    kind: "quiet"
    text: "Close"
    onClicked: root.closeAsked()
  }
}
