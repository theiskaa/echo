import QtQuick

// A glyph in a circle that lights under the pointer: the sidebar's toggle, the gear, the pencil.
Item {
  id: root

  property string glyph: ""
  property real side: 28
  property real glyphSize: 15
  property real weight: 1.3
  property color ink: Look.glyph
  // A hairline ring round it.
  property bool ringed: false
  // Sits on a quiet ground of its own even when nothing is over it.
  property bool grounded: false

  signal clicked()

  implicitWidth: side
  implicitHeight: side
  width: side
  height: side
  opacity: enabled ? 1 : 0.4

  Rectangle {
    anchors.fill: parent
    radius: width / 2
    color: root.grounded ? (area.pressed ? Look.fillPressed : Look.fill) : "transparent"
    border.width: root.ringed ? 1 : 0
    border.color: Look.toggleStroke
    border.pixelAligned: false
  }
  Rectangle {
    anchors.fill: parent
    radius: width / 2
    color: area.pressed ? Look.controlPressed : Look.glyphHover
    visible: !root.grounded
    opacity: area.containsMouse || area.pressed ? 1 : 0
    Behavior on opacity {
      NumberAnimation { duration: area.containsMouse ? Look.hoverIn : Look.hoverOut; easing.type: Easing.OutQuad }
    }
  }
  Icon {
    anchors.centerIn: parent
    name: root.glyph
    size: root.glyphSize
    color: root.ink
    weight: root.weight
  }
  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    onClicked: root.clicked()
  }
}
