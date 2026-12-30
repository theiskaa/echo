import QtQuick

// The settings' page for the devices that open this computer without asking: each on a card, with what it may do.
Column {
  id: root

  signal codeAsked()
  // The button with three dots on a device's card was pressed.
  signal moreAsked(var device, Item from)

  // The computers this one opens, by key: a device that is one of them is opened from here too.
  readonly property var opened: {
    var keys = ({})
    for (var i = 0; i < Echo.paired.length; i++) if (Echo.paired[i].key) keys[Echo.paired[i].key] = true
    return keys
  }

  spacing: 9

  // No device yet.
  Rectangle {
    visible: Echo.devices.length === 0
    width: parent.width
    height: none.height + 52
    radius: 11
    color: Look.settingsGroup

    Column {
      id: none
      y: 26
      width: parent.width

      Words {
        anchors.horizontalCenter: parent.horizontalCenter
        text: "No devices yet"
        size: 13.5
        weight: Look.semibold
      }
      Item { width: 1; height: 2 }
      Words {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(implicitWidth, parent.width - 40)
        text: "Pair an iPhone or iPad here, or a computer in Echo's main window."
        size: 11.5
        color: Look.secondary
      }
      Item { width: 1; height: 12 }
      CapsuleButton {
        anchors.horizontalCenter: parent.horizontalCenter
        kind: "quiet"
        text: "Pair iPhone or iPad…"
        onClicked: root.codeAsked()
      }
    }
  }

  Item {
    visible: Echo.devices.length > 0
    width: parent.width
    height: 17

    Words {
      x: 12
      anchors.verticalCenter: parent.verticalCenter
      text: "Paired with This Computer"
      size: 13.5
      weight: Look.bold
    }
    Words {
      id: pair
      anchors.right: parent.right
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      text: "Pair iPhone or iPad…"
      size: 13
      color: Look.accent
      opacity: pairArea.pressed ? 0.6 : 1

      MouseArea {
        id: pairArea
        anchors.fill: parent
        anchors.margins: -5
        cursorShape: Qt.PointingHandCursor
        onClicked: root.codeAsked()
      }
    }
  }

  Grid {
    visible: Echo.devices.length > 0
    width: parent.width
    columns: 2
    spacing: 12

    Repeater {
      model: Echo.devices

      Rectangle {
        id: card

        required property var modelData
        readonly property string glyph: Echo.kindGlyph(modelData.kind, modelData.name)

        width: (root.width - 12) / 2
        height: 110
        radius: 11
        color: Look.settingsGroup

        Rectangle {
          id: tile
          x: 14
          y: 14
          width: 44
          height: 44
          radius: 8
          color: Look.settingsPage

          Icon {
            anchors.centerIn: parent
            name: card.glyph
            size: card.glyph === "phone" ? 12.5 : card.glyph === "tablet" ? 16.5 : card.glyph === "laptop" ? 26 : 22
            color: Look.label
            weight: 1.3
            soft: 0.3
          }
        }
        Column {
          anchors.left: tile.right
          anchors.leftMargin: 11
          anchors.right: more.left
          anchors.rightMargin: 8
          anchors.verticalCenter: tile.verticalCenter
          spacing: 1

          Words {
            width: parent.width
            text: card.modelData.name
            size: 14
            weight: Look.semibold
            wrapMode: Text.Wrap
            maximumLineCount: 2
          }
          Words {
            width: parent.width
            text: root.opened[card.modelData.key] ? "Opens it without asking. This computer opens it too."
              : "Opens it without asking"
            size: 11.5
            color: Look.secondary
            wrapMode: Text.Wrap
            maximumLineCount: 2
          }
        }
        GlyphButton {
          id: more
          anchors.right: parent.right
          anchors.rightMargin: 14
          anchors.verticalCenter: tile.verticalCenter
          side: 24
          glyph: "more"
          glyphSize: 12
          ink: Look.label
          grounded: true
          onClicked: root.moreAsked(card.modelData, more)
        }

        Row {
          x: 14
          y: 72
          spacing: 6

          Chip { glyph: "pointer"; glyphSize: 7.5; text: "Control" }
          Chip { glyph: "sound"; glyphSize: 11; text: "Sound"; may: card.modelData.hear === true }
          Chip { glyph: "unlock"; glyphSize: 10.5; text: "Unlock"; may: card.modelData.unlock === true }
        }
      }
    }
  }

  Words {
    visible: Echo.devices.length > 0
    x: 12
    width: parent.width - 24
    text: Echo.problem !== "" ? Echo.problem
      : (Echo.session !== null
        ? "Sound and Unlock can be turned on, in a device's More menu (⋯), once no device is connected. "
        : "Turn on Sound or Unlock in a device's More menu (⋯). ")
      + "Sound lets it hear everything this computer plays. Unlock lets it type this computer's password at the lock "
      + "screen. Echo never keeps the password."
    size: 11.5
    color: Echo.problem !== "" ? Look.label : Look.secondary
    wrapMode: Text.Wrap
    elide: Text.ElideNone
  }
}
