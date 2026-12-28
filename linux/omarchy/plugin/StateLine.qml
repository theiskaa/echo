import QtQuick

// What state something is in: a dot where the state has a colour, then the words.
Row {
  id: root

  property string text: ""
  // live (green), waiting (orange), ended (grey), acting (accent), or none.
  property string dot: ""
  property real size: 11
  property color color: Look.secondary
  // The most width the line may take; none, and it is as wide as its words.
  property real limit: 0

  spacing: 5

  Rectangle {
    visible: root.dot !== ""
    anchors.verticalCenter: parent.verticalCenter
    width: 6
    height: 6
    radius: 3
    color: root.dot === "live" ? Look.live : root.dot === "waiting" ? Look.waiting : root.dot === "acting" ? Look.accent : Look.badge
  }
  Words {
    anchors.verticalCenter: parent.verticalCenter
    width: root.limit > 0 ? Math.min(implicitWidth, Math.max(0, root.limit - (root.dot !== "" ? 11 : 0))) : implicitWidth
    text: root.text
    size: root.size
    color: root.color
  }
}
