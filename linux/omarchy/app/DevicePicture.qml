import QtQuick

// This computer's picture in the settings, where the Mac shows its own model: a screen of sky blue, on a laptop's
// base or on a stand.
Item {
  id: root

  // "laptop", or anything else for a screen on a stand.
  property string glyph: "laptop"

  readonly property bool laptop: glyph === "laptop"
  readonly property color bezel: "#0a0a0b"
  readonly property color edge: "#6a6a70"

  implicitWidth: 112
  implicitHeight: 112

  Item {
    anchors.centerIn: parent
    width: 101
    height: root.laptop ? 60 : 74

    // The lid, or the screen.
    Rectangle {
      id: lid
      anchors.horizontalCenter: parent.horizontalCenter
      width: root.laptop ? 80 : 96
      height: root.laptop ? 54 : 60
      radius: root.laptop ? 3 : 4
      color: root.bezel
      border.width: 0.75
      border.color: root.edge
      border.pixelAligned: false

      Rectangle {
        x: root.laptop ? 1.5 : 2.5
        y: x
        width: parent.width - x * 2
        height: parent.height - y - (root.laptop ? 3.5 : 2.5)
        radius: root.laptop ? 1.5 : 2
        gradient: Gradient {
          GradientStop { position: 0; color: "#3987cf" }
          GradientStop { position: 1; color: "#5cb0f2" }
        }
      }
      Rectangle {
        visible: root.laptop
        anchors.horizontalCenter: parent.horizontalCenter
        y: 1
        width: 9
        height: 2.5
        radius: 1
        color: root.bezel
      }
    }

    // A laptop's base, with the groove a thumb opens it by.
    Rectangle {
      visible: root.laptop
      y: lid.height + 0.5
      width: parent.width
      height: 5
      radius: 2
      gradient: Gradient {
        GradientStop { position: 0; color: "#8f8f95" }
        GradientStop { position: 0.45; color: "#e4e4e8" }
        GradientStop { position: 1; color: "#8a8a90" }
      }
      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 14
        height: 1.5
        radius: 0.75
        color: "#f6f6f8"
      }
    }

    // A screen's stand.
    Rectangle {
      visible: !root.laptop
      anchors.horizontalCenter: parent.horizontalCenter
      y: lid.height
      width: 16
      height: 11
      gradient: Gradient {
        GradientStop { position: 0; color: "#7c7c82" }
        GradientStop { position: 1; color: "#c9c9ce" }
      }
    }
    Rectangle {
      visible: !root.laptop
      anchors.horizontalCenter: parent.horizontalCenter
      y: lid.height + 10.5
      width: 38
      height: 3.5
      radius: 1.75
      gradient: Gradient {
        GradientStop { position: 0; color: "#e4e4e8" }
        GradientStop { position: 1; color: "#9a9aa0" }
      }
    }
  }
}
