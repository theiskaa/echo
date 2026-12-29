import QtQuick

// A computer in a row: its tile, then its name over the state it is in.
Item {
  id: root

  property string glyph: "laptop"
  property string name: ""
  property string line: ""
  property string dot: ""
  property bool dimmed: false
  // Drawn in the status colour: the device using this computer.
  property bool lit: false
  property color lineColor: Look.secondary

  implicitHeight: Look.tile
  height: Look.tile

  Tile {
    id: tile
    anchors.verticalCenter: parent.verticalCenter
    glyph: root.glyph
    dimmed: root.dimmed
    visible: !root.lit
  }
  Rectangle {
    visible: root.lit
    anchors.fill: tile
    radius: width / 2
    color: Look.status
    Icon {
      anchors.centerIn: parent
      name: root.glyph
      size: tile.across(root.glyph)
      color: Look.statusInk
      weight: 1.15
      soft: 0.35
    }
  }
  Column {
    anchors.left: tile.right
    anchors.leftMargin: 10
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    spacing: 1

    Words {
      width: parent.width
      text: root.name
      weight: Look.medium
      color: root.dimmed ? Look.secondary : Look.label
      elide: Text.ElideMiddle
    }
    StateLine {
      visible: root.line !== ""
      limit: parent.width
      text: root.line
      dot: root.dot
      color: root.lineColor
    }
  }
}
