import QtQuick

// The page that pairs: the computers found nearby, and the other ways in.
Item {
  id: root

  // What Return does on this page.
  function act() { Echo.look() }

  Flickable {
    anchors.fill: parent
    contentHeight: Math.max(height, column.height + 64)
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
      id: column
      y: Math.max(32, Math.round((root.height - height) / 2))
      width: Math.min(400, parent.width - 64)
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 40

      Column {
        width: parent.width

        Item {
          width: parent.width
          height: 68

          Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            spacing: 41

            Icon {
              anchors.bottom: parent.bottom
              name: "laptop"
              size: 90
              color: Look.secondary
              weight: 2.4
              soft: 0.26
            }
            Icon {
              anchors.bottom: parent.bottom
              name: "desktop"
              size: 75
              color: Look.secondary
              weight: 2.4
              soft: 0.26
            }
          }
        }
        Item { width: 1; height: 25 }
        Words {
          width: parent.width
          height: 24
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          text: Echo.paired.length === 0 ? "Pair your first computer" : "Pair a computer"
          size: 20
          weight: Look.semibold
        }
        Item { width: 1; height: 8 }
        Words {
          width: Math.min(280, parent.width)
          anchors.horizontalCenter: parent.horizontalCenter
          horizontalAlignment: Text.AlignHCenter
          text: "On your other computer, open Echo and turn on sharing. Then click Look Again."
          color: Look.secondary
          wrapMode: Text.Wrap
          elide: Text.ElideNone
          lineHeightMode: Text.FixedHeight
          lineHeight: 18
        }
        Item { width: 1; height: 20 }
        CapsuleButton {
          anchors.horizontalCenter: parent.horizontalCenter
          size: "page"
          // The one thing to do here while nothing is found.
          kind: Echo.nearby.length === 0 && !Echo.looking ? "primary" : "plain"
          text: Echo.looking ? "Looking…" : "Look Again"
          glyph: "again"
          busy: Echo.looking
          enabled: !Echo.looking
          onClicked: Echo.look()
        }
      }

      Group {
        visible: Echo.nearby.length > 0
        width: parent.width
        title: "Nearby Computers"

        Repeater {
          model: Echo.nearby

          FormRow {
            id: found
            required property var modelData
            readonly property var says: Echo.stateOf(modelData)

            glyph: Echo.glyphFor(modelData.name)
            name: modelData.name
            detail: says.text
            detailDot: says.dot
            faded: Echo.pending

            CapsuleButton {
              anchors.verticalCenter: parent.verticalCenter
              text: "Pair"
              enabled: !Echo.pending
              onClicked: Echo.open(found.modelData)
            }
          }
        }
      }

      Group {
        width: parent.width
        title: "You can also"

        FormRow {
          glyph: Echo.hereGlyph
          name: "Share this computer"
          detail: "So your other devices can open it."

          EchoSwitch {
            anchors.verticalCenter: parent.verticalCenter
            checked: Echo.turning ? Echo.wanted : Echo.shared
            busy: Echo.turning
            onAsked: function(on) { Echo.share(on) }
          }
        }
        FormRow {
          glyph: "phone"
          name: "Pair iPhone or iPad"
          detail: Echo.shared ? "Scan a code with Echo on your iPhone or iPad." : "Turns on sharing, then shows a code."

          CapsuleButton {
            anchors.verticalCenter: parent.verticalCenter
            text: "Show Code"
            onClicked: Echo.codeOver("window")
          }
        }
      }
    }
  }
}
