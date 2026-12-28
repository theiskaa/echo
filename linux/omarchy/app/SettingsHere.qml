import QtQuick

// The settings' page for this computer: what it is called and whether it is shared, and the ways a new device is
// paired with it.
Column {
  id: root

  signal codeAsked()
  signal findAsked()

  readonly property int count: Echo.devices.length
  readonly property string standing: {
    if (!Echo.shared) return "Not shared · " + (Echo.stuck !== "" ? "There is a problem" : "No device can open it")
    if (count === 0) return "Shared · No device can open it without asking"
    return "Shared · " + (count === 1 ? "1 device can open it" : count + " devices can open it")
  }

  spacing: 28

  Rectangle {
    width: parent.width
    height: rows.height
    radius: 11
    color: Look.settingsGroup

    Column {
      id: rows
      width: parent.width

      Item {
        width: parent.width
        height: Math.max(152, words.height + 40)

        DevicePicture {
          x: 22
          anchors.verticalCenter: parent.verticalCenter
          glyph: Echo.hereGlyph
        }
        Column {
          id: words
          x: 154
          width: parent.width - x - 22
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6

          Words {
            width: parent.width
            text: Echo.here
            size: 24
            weight: Look.bold
            wrapMode: Text.Wrap
            maximumLineCount: 2
          }
          StateLine {
            limit: parent.width
            size: 12.5
            text: root.standing
            dot: Echo.shared ? "live" : Echo.stuck !== "" ? "waiting" : "ended"
          }
          Row {
            spacing: 6
            Icon {
              anchors.verticalCenter: parent.verticalCenter
              name: Echo.hereGlyph
              size: Echo.hereGlyph === "laptop" ? 16 : 13
              color: Look.secondary
              weight: 1.1
            }
            Words {
              anchors.verticalCenter: parent.verticalCenter
              text: "Your other devices see this name."
              size: 11.5
              color: Look.secondary
            }
          }
        }
      }

      Rectangle {
        x: 12
        width: parent.width - 24
        height: 1
        color: Look.divider
      }
      Item {
        width: parent.width
        height: 48

        Column {
          x: 12
          width: share.x - 12 - x
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2

          Words {
            width: parent.width
            text: "Share this computer"
            size: 13.5
          }
          Words {
            width: parent.width
            text: "Lets devices you approved open it."
            size: 11.5
            color: Look.secondary
          }
        }
        EchoSwitch {
          id: share
          anchors.right: parent.right
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          checked: Echo.turning ? Echo.wanted : Echo.shared
          busy: Echo.turning
          onAsked: function(on) { Echo.share(on) }
        }
      }

      Rectangle {
        visible: Echo.stuck !== ""
        x: 12
        width: parent.width - 24
        height: 1
        color: Look.divider
      }
      Item {
        visible: Echo.stuck !== ""
        width: parent.width
        height: Math.max(41, said.height + 16)

        Icon {
          x: 12
          anchors.verticalCenter: parent.verticalCenter
          name: "warning"
          size: 13
          color: Look.waiting
        }
        Words {
          id: said
          x: 34
          width: again.x - 12 - x
          anchors.verticalCenter: parent.verticalCenter
          text: Echo.stuck
          size: 11.5
          wrapMode: Text.Wrap
          maximumLineCount: 3
        }
        CapsuleButton {
          id: again
          anchors.right: parent.right
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          kind: "quiet"
          text: "Try Again"
          enabled: !Echo.turning
          onClicked: Echo.share(true)
        }
      }
    }
  }

  Column {
    width: parent.width
    spacing: 9

    Words {
      x: 12
      text: "New Devices"
      size: 13.5
      weight: Look.bold
    }
    Row {
      spacing: 12

      Rectangle {
        width: (root.width - 12) / 2
        height: 120
        radius: 11
        color: Look.settingsGroup

        // A code that says nothing, faintly: the place of the one a phone scans.
        Item {
          x: 14
          y: 14
          width: 92
          height: 92
          // The pattern is 168.4 across in the tile's 220, and starts 25.4 in.
          CodeTile {
            x: -25.4 * scale
            y: x
            bare: true
            scale: 92 / 168.4
            transformOrigin: Item.TopLeft
          }
        }
        Column {
          x: 120
          y: 14
          width: parent.width - x - 14

          Words {
            width: parent.width
            text: "Pair iPhone or iPad"
            size: 13.5
          }
          Words {
            width: parent.width
            text: "Scan a code with Echo on your iPhone or iPad."
            size: 11.5
            color: Look.secondary
            wrapMode: Text.Wrap
            maximumLineCount: 2
          }
          Item { width: 1; height: 12 }
          CapsuleButton {
            kind: "quiet"
            text: "Show Code"
            onClicked: root.codeAsked()
          }
        }
      }

      Rectangle {
        width: (root.width - 12) / 2
        height: 120
        radius: 11
        color: Look.settingsGroup

        Item {
          x: 14
          y: 14
          width: 92
          height: 92
          Icon {
            anchors.centerIn: parent
            name: "computers"
            size: 64
            color: Look.tertiary
            weight: 2.6
            soft: 0.25
          }
        }
        Column {
          x: 120
          y: 14
          width: parent.width - x - 14

          Words {
            width: parent.width
            text: "Pair a computer"
            size: 13.5
          }
          Words {
            width: parent.width
            text: "Find a Mac or another computer with Echo."
            size: 11.5
            color: Look.secondary
            wrapMode: Text.Wrap
            maximumLineCount: 2
          }
          Item { width: 1; height: 12 }
          CapsuleButton {
            kind: "quiet"
            text: "Find Computers"
            onClicked: root.findAsked()
          }
        }
      }
    }
  }
}
