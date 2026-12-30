import QtQuick

// The window's side: this computer and its switch, the computers it opens, those found nearby, and the gear.
Item {
  id: root

  // A heading over a part of the list. The first stands closer to what is above it.
  component Heading: Item {
    property string text: ""
    property bool first: false
    width: parent ? parent.width : 0
    height: (first ? 4 : 14) + 14 + 6

    Words {
      x: Look.sidebarInset
      y: parent.first ? 4 : 14
      height: 14
      verticalAlignment: Text.AlignVCenter
      text: parent.text
      size: 11
      weight: Look.semibold
      color: Look.secondary
    }
  }

  Column {
    id: top
    x: Look.sidebarInset
    y: Look.titleBand
    width: parent.width - Look.sidebarInset * 2
    spacing: 2

    Heading { text: "This Computer"; first: true }

    Item {
      width: parent.width
      height: Look.rowHeight

      MacLabel {
        anchors.left: parent.left
        anchors.leftMargin: Look.sidebarInset
        anchors.right: share.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        glyph: Echo.hereGlyph
        name: Echo.here
        line: Echo.shared ? "Sharing is on" : "Not shared"
      }
      EchoSwitch {
        id: share
        anchors.right: parent.right
        anchors.rightMargin: Look.sidebarInset
        anchors.verticalCenter: parent.verticalCenter
        checked: Echo.turning ? Echo.wanted : Echo.shared
        busy: Echo.turning
        onAsked: function(on) { Echo.share(on) }
      }
    }

    // Whoever uses this computer now.
    Item {
      visible: Echo.session !== null
      width: parent.width
      height: Look.rowHeight

      MacLabel {
        anchors.left: parent.left
        anchors.leftMargin: Look.sidebarInset
        anchors.right: stop.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        lit: true
        glyph: Echo.session ? Echo.kindGlyph(Echo.session.kind, Echo.session.viewer) : "phone"
        name: Echo.session ? Echo.session.viewer : ""
        line: "Controlling"
      }
      CapsuleButton {
        id: stop
        anchors.right: parent.right
        anchors.rightMargin: Look.sidebarInset
        anchors.verticalCenter: parent.verticalCenter
        text: "Stop"
        onClicked: Echo.stopSession()
      }
    }
    // While it hears this computer, that is said, with the way to stop it.
    Item {
      visible: Echo.session !== null && Echo.session.hears === true
      x: Look.sidebarInset
      width: parent.width - Look.sidebarInset * 2
      height: 32

      Icon {
        x: (Look.tile - width) / 2
        anchors.verticalCenter: silence.verticalCenter
        name: "sound"
        size: 13
        color: Look.secondary
      }
      Words {
        anchors.left: parent.left
        anchors.leftMargin: Look.tile + 10
        anchors.right: silence.left
        anchors.rightMargin: 6
        anchors.verticalCenter: silence.verticalCenter
        text: "Hears this computer"
        size: 11
        color: Look.secondary
      }
      GlyphButton {
        id: silence
        anchors.right: parent.right
        side: 24
        glyph: "mute"
        glyphSize: 13
        ink: Look.label
        grounded: true
        onClicked: Echo.stopSound()
      }
    }

    // Something asked of this computer didn't happen.
    Row {
      visible: Echo.problem !== "" || Echo.stuck !== ""
      x: Look.sidebarInset
      width: parent.width - Look.sidebarInset * 2
      topPadding: 2
      bottomPadding: 4
      spacing: 6

      Rectangle {
        y: 3
        width: 12
        height: 12
        radius: 6
        color: Look.waiting
        Icon { anchors.centerIn: parent; name: "mark"; size: 2.4; color: Look.ink; weight: 1.5 }
      }
      Words {
        width: parent.width - 18
        text: Echo.problem !== "" ? Echo.problem : Echo.stuck
        size: 11
        color: Look.secondary
        wrapMode: Text.Wrap
        elide: Text.ElideNone
      }
    }

    Heading { text: "Your Computers" }
  }

  Flickable {
    id: list
    anchors.top: top.bottom
    anchors.topMargin: 2
    anchors.bottom: foot.top
    x: Look.sidebarInset
    width: parent.width - Look.sidebarInset * 2
    contentHeight: rows.height + 10
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
      id: rows
      width: parent.width
      spacing: 2

      // Nothing is listed yet, and the first look is under way.
      Item {
        visible: Echo.looking && !Echo.chose && Echo.paired.length === 0
        width: parent.width
        height: Look.rowHeight

        Item {
          id: mark
          x: Look.sidebarInset
          anchors.verticalCenter: parent.verticalCenter
          width: Look.tile
          height: Look.tile

          EchoMark {
            anchors.centerIn: parent
            markHeight: 13
            color: Look.secondary
            SequentialAnimation on opacity {
              running: parent.visible
              loops: Animation.Infinite
              NumberAnimation { from: 1; to: 0.45; duration: 800; easing.type: Easing.InOutSine }
              NumberAnimation { from: 0.45; to: 1; duration: 800; easing.type: Easing.InOutSine }
            }
          }
        }
        Words {
          anchors.left: mark.right
          anchors.leftMargin: 10
          anchors.right: parent.right
          anchors.rightMargin: 4
          anchors.verticalCenter: parent.verticalCenter
          text: "Looking for computers…"
          size: 12
          color: Look.secondary
        }
      }

      Repeater {
        model: Echo.paired

        SidebarRow {
          id: row
          required property var modelData
          readonly property var says: Echo.stateOf(modelData)

          width: rows.width
          chosen: Echo.chosen === Echo.idOf(modelData)
          onClicked: Echo.choose(Echo.idOf(modelData))
          onDoubleClicked: {
            if (modelData.otherKey) Echo.check(modelData)
            else if (Echo.canOpen(modelData)) Echo.open(modelData)
          }

          MacLabel {
            anchors.fill: parent
            glyph: Echo.glyphFor(row.modelData.name)
            name: row.modelData.name
            line: row.says.text
            dot: row.says.dot
            dimmed: row.says.dimmed
          }
        }
      }

      SidebarRow {
        width: rows.width
        // With no computer to choose instead, the page it stands for is all there is.
        chosen: Echo.chosen === "" && Echo.phase === "idle" && Echo.macs.length > 0
        onClicked: Echo.choose("")

        Tile {
          id: link
          anchors.verticalCenter: parent.verticalCenter
          glyph: "link"
          dashed: true
          ink: Look.secondary
        }
        Words {
          anchors.left: link.right
          anchors.leftMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          text: "Pair…"
          weight: Look.medium
          color: Look.secondary
        }
      }

      Heading {
        visible: Echo.nearby.length > 0
        text: "Nearby, not paired"
      }

      Repeater {
        model: Echo.nearby

        SidebarRow {
          id: found
          required property var modelData
          readonly property var says: Echo.stateOf(modelData)

          width: rows.width
          chosen: Echo.chosen === Echo.idOf(modelData)
          onClicked: Echo.choose(Echo.idOf(modelData))
          onDoubleClicked: if (Echo.canOpen(modelData)) Echo.open(modelData)

          MacLabel {
            anchors.left: parent.left
            anchors.right: pair.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            glyph: Echo.glyphFor(found.modelData.name)
            name: found.modelData.name
            line: found.says.text
            dot: found.says.dot
          }
          CapsuleButton {
            id: pair
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "Pair"
            enabled: !Echo.pending
            onClicked: Echo.open(found.modelData)
          }
        }
      }
    }
  }

  Item {
    id: foot
    anchors.bottom: parent.bottom
    width: parent.width
    height: 28 + 12

    GlyphButton {
      x: 14
      glyph: "gear"
      glyphSize: 16
      onClicked: Echo.settings = true
    }
  }
}
