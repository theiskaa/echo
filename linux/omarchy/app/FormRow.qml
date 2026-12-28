import QtQuick

// A row of a group: a tile, a name over a detail, and what the row ends in.
Item {
  id: root

  property string name: ""
  property string detail: ""
  property string detailDot: ""
  // A device's glyph in a tile before the name, or none.
  property string glyph: ""
  // Words the row ends in.
  property string value: ""
  property bool faded: false
  default property alias trailing: tail.data

  readonly property real lead: 10 + (glyph !== "" ? 26 + 10 : 0)

  width: parent ? parent.width : 0
  implicitHeight: Math.max(36, Math.ceil(texts.implicitHeight) + 16)
  height: implicitHeight

  Rectangle {
    visible: !root.Positioner.isFirstItem
    x: root.lead
    width: root.width - root.lead - 10
    height: 1
    color: Look.divider
    opacity: 0.6
  }
  Tile {
    visible: root.glyph !== ""
    x: 10
    anchors.verticalCenter: parent.verticalCenter
    side: 26
    glyph: root.glyph
    opacity: root.faded ? 0.5 : 1
  }
  Column {
    id: texts
    x: root.lead
    width: Math.max(0, tail.x - 8 - x)
    anchors.verticalCenter: parent.verticalCenter
    spacing: 1
    opacity: root.faded ? 0.5 : 1

    Words {
      width: parent.width
      text: root.name
    }
    StateLine {
      visible: root.detail !== ""
      limit: parent.width
      text: root.detail
      dot: root.detailDot
    }
  }
  Row {
    id: tail
    anchors.right: parent.right
    anchors.rightMargin: 10
    anchors.verticalCenter: parent.verticalCenter
    spacing: 8

    Words {
      visible: root.value !== ""
      anchors.verticalCenter: parent.verticalCenter
      width: Math.min(implicitWidth, root.width - 130)
      text: root.value
      color: Look.secondary
      elide: Text.ElideMiddle
    }
  }
}
