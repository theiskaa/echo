import QtQuick

// What a device may do with this computer, as a word in a small box: filled where it may, an outline where it
// may not.
Rectangle {
  id: root

  property string glyph: ""
  property real glyphSize: 10
  property string text: ""
  property bool may: true

  implicitWidth: Math.ceil(row.implicitWidth) + 18
  implicitHeight: 24
  width: implicitWidth
  height: implicitHeight
  radius: 8
  color: may ? Look.fill : "transparent"
  border.width: may ? 0 : 1
  border.color: Look.controlStroke
  border.pixelAligned: false

  Row {
    id: row
    anchors.centerIn: parent
    spacing: 5
    opacity: root.may ? 1 : 0.55

    Icon {
      anchors.verticalCenter: parent.verticalCenter
      name: root.glyph
      size: root.glyphSize
      color: root.may ? Look.label : Look.secondary
      weight: 1.3
    }
    Words {
      anchors.verticalCenter: parent.verticalCenter
      text: root.text
      size: 11
      weight: Look.medium
      color: root.may ? Look.label : Look.secondary
    }
  }
}
