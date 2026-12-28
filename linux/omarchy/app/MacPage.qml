import QtQuick

// A computer's page: what it is, how it stands, and the button that opens it.
Item {
  id: root

  // The computer, as `echo-linux list` gives it.
  property var mac: null

  signal forgetAsked()

  readonly property bool paired: !!mac && mac.paired === true
  readonly property bool otherKey: !!mac && !!mac.otherKey
  readonly property bool reachable: Echo.canOpen(mac)
  readonly property bool sharing: !!mac && mac.sharing === true
  readonly property string note: !mac ? ""
    : !paired ? "It will ask someone there to allow this computer."
    : !otherKey && reachable && !mac.opened ? "Not opened from this computer yet"
    : ""
  // Where the column starts: lifted a little above the card's middle, as on a Mac.
  readonly property real lead: Math.max(16, Math.round((height - Look.pageLift - Look.pageHeight) / 2))

  // What Return does on this page.
  function act() {
    if (naming.visible) return
    if (otherKey) Echo.check(mac)
    else if (reachable) Echo.open(mac)
    else Echo.look()
  }
  function rename() {
    if (!paired) return
    naming.text = mac.name
    naming.visible = true
    naming.selectAll()
    naming.forceActiveFocus()
  }
  onMacChanged: naming.visible = false

  Flickable {
    anchors.fill: parent
    contentHeight: root.lead + column.height + 24
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Item {
      id: column
      y: root.lead
      width: Math.min(420, parent.width - 32)
      height: below.y + below.height
      anchors.horizontalCenter: parent.horizontalCenter

      DeviceFigure {
        id: figure
        anchors.horizontalCenter: parent.horizontalCenter
        glyph: root.mac ? Echo.glyphFor(root.mac.name) : "laptop"
        badge: root.otherKey ? "waiting" : root.sharing ? "ready" : ""
        faded: !root.otherKey && !root.reachable
      }

      // The name, with the pencil hanging off its end: the name alone is centred.
      Item {
        id: named
        y: 133
        width: parent.width
        height: 31

        Words {
          id: name
          visible: !naming.visible
          anchors.centerIn: parent
          width: Math.min(implicitWidth, parent.width - 64)
          text: root.mac ? root.mac.name : ""
          size: 26
          weight: Look.semibold
          elide: Text.ElideMiddle
        }
        GlyphButton {
          visible: root.paired && !naming.visible
          anchors.left: name.right
          anchors.leftMargin: 4
          anchors.verticalCenter: parent.verticalCenter
          anchors.verticalCenterOffset: 1
          side: 24
          glyph: "pencil"
          glyphSize: 11
          weight: 1.4
          grounded: true
          onClicked: root.rename()
        }
        Rectangle {
          visible: naming.visible
          anchors.centerIn: parent
          width: Math.min(parent.width, Math.max(160, naming.contentWidth + 28))
          height: 36
          radius: 10
          color: Look.fill
          border.width: 1
          border.color: Look.accent
        }
        TextInput {
          id: naming
          visible: false
          anchors.centerIn: parent
          width: Math.min(parent.width - 28, Math.max(132, contentWidth))
          horizontalAlignment: TextInput.AlignHCenter
          clip: true
          color: Look.label
          selectionColor: Look.accentHeld
          selectedTextColor: Look.label
          font.family: Look.family
          font.pixelSize: 26
          font.weight: Look.semibold
          maximumLength: 64
          // The key ends here: the same Return must not go on to open the computer.
          function take() {
            Echo.rename(root.mac, text)
            visible = false
          }
          Keys.onReturnPressed: take()
          Keys.onEnterPressed: take()
          Keys.onEscapePressed: visible = false
          onActiveFocusChanged: if (!activeFocus) visible = false
        }
      }

      Words {
        id: stands
        y: 167
        width: parent.width
        height: 15
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: Echo.pageStateOf(root.mac)
        color: Look.secondary
      }

      CapsuleButton {
        id: main
        y: 201
        anchors.horizontalCenter: parent.horizontalCenter
        size: "page"
        kind: root.otherKey || root.reachable ? "primary" : "plain"
        text: root.otherKey ? "Check…" : root.reachable ? "Open" : "Look Again"
        glyph: root.otherKey || root.reachable ? "" : "again"
        trailingGlyph: root.otherKey || root.reachable ? "return" : ""
        busy: !root.otherKey && !root.reachable && Echo.looking
        enabled: !Echo.pending
        onClicked: root.act()
      }

      Column {
        id: below
        y: main.y + main.height
        width: parent.width

        Item { width: 1; height: 12; visible: root.note !== "" }
        Words {
          visible: root.note !== ""
          width: parent.width
          height: 15
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          text: root.note
          size: 12
          color: Look.secondary
        }

        Item { width: 1; height: 18; visible: root.paired }
        Group {
          visible: root.paired
          width: Math.min(340, parent.width)
          anchors.horizontalCenter: parent.horizontalCenter

          FormRow {
            name: "Last opened"
            value: root.mac ? Echo.openedWords(root.mac.opened) : ""
          }
          FormRow {
            name: "Address"
            value: root.mac ? root.mac.address : ""
          }
        }

        Item { width: 1; height: 16; visible: root.paired }
        Words {
          visible: root.paired
          anchors.horizontalCenter: parent.horizontalCenter
          height: 16
          verticalAlignment: Text.AlignVCenter
          text: "Forget…"
          color: Look.destructive
          opacity: forgetting.pressed ? 0.6 : 1

          MouseArea {
            id: forgetting
            anchors.fill: parent
            anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            onClicked: root.forgetAsked()
          }
        }
      }
    }
  }
}
