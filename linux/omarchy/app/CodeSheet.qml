import QtQuick

// The sheet that pairs an iPhone or iPad: the code it scans, and, once it has, the question whether to let it in.
Item {
  id: root

  readonly property var request: Echo.request
  // A device that scanned the code is asking: the sheet turns to the question, unless the bar already puts it
  // over the whole screen.
  readonly property bool asks: request !== null && !request.code && !Echo.carded
  // The device it was for is in: the sheet has no more use.
  readonly property real since: Echo.session ? Echo.session.since : 0
  onSinceChanged: {
    if (!Echo.sheet || !visible) return
    if (since > 0) close()
    // The device in the way of a code has gone: the code is asked for again.
    else if (problem !== "") Echo.showCode()
  }
  readonly property bool stopped: Echo.pairing !== null && Echo.pairing.stopped === true
  readonly property string problem: Echo.pairing !== null && Echo.pairing.problem ? String(Echo.pairing.problem) : ""
  readonly property bool off: !Echo.shared && !Echo.turning && !Echo.codeWanted

  function close() {
    Echo.closeSheet()
  }
  // What Return does, and Escape. Neither answers a device's asking.
  function act() {
    if (!asks) scan.act()
  }
  function leave() {
    if (asks) question.deny()
    else close()
  }

  Rectangle {
    anchors.fill: parent
    color: Look.scrim
    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.AllButtons
      onWheel: function(wheel) { wheel.accepted = true }
    }
  }

  Rectangle {
    id: card
    anchors.centerIn: parent
    width: 340
    height: (root.asks ? question.height : scan.height) + 24 + 24
    radius: 22
    color: Look.floating
    border.width: 1
    border.color: Look.floatingStroke
    border.pixelAligned: false
    Behavior on height { NumberAnimation { duration: Look.panelChange; easing.type: Easing.OutCubic } }
    clip: true

    PairCode {
      id: scan
      visible: !root.asks
      x: 24
      y: 24
      width: parent.width - 48
      off: root.off
      asking: root.request !== null
      problem: root.problem
      stopped: root.stopped
      rows: Echo.shared ? Echo.codeRows : []
      blocker: Echo.session ? String(Echo.session.viewer) : ""
      address: Echo.host && Echo.host.addresses && Echo.host.addresses.length > 0 ? String(Echo.host.addresses[0]) : ""
      onAgainAsked: Echo.showCode()
      onStopAsked: Echo.stopSession()
      onCloseAsked: root.close()
    }

    Approval {
      id: question
      visible: root.asks
      x: 24
      y: 24
      width: parent.width - 48
      request: root.asks ? root.request : null
      // Let in, it has no more use for the code.
      onAnswered: function(id, allow) {
        if (allow) {
          Echo.allow(id)
          root.close()
        } else {
          Echo.deny(id)
        }
      }
      onStopAsked: Echo.stopSession()
    }
  }
}
