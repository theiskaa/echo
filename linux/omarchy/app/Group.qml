import QtQuick

// Rows in one rounded box, a line between them, under an optional title.
Column {
  id: root

  property string title: ""
  default property alias rows: box.data

  spacing: 8

  Words {
    visible: root.title !== ""
    x: 10
    height: 14
    verticalAlignment: Text.AlignVCenter
    text: root.title
    size: 11
    weight: Look.semibold
    color: Look.secondary
  }
  Rectangle {
    width: root.width
    height: box.height
    radius: 12
    color: Look.group
    border.width: 1
    border.color: Look.groupStroke
    border.pixelAligned: false

    Column {
      id: box
      width: parent.width
    }
  }
}
