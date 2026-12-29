import QtQuick

// The small wheel that turns while something is on its way: eight ticks, each fainter than the one before.
Item {
  id: root

  property real size: 14
  property color color: Look.secondary
  property bool running: visible
  property int step: 0

  implicitWidth: size
  implicitHeight: size
  width: size
  height: size

  Repeater {
    model: 8
    Item {
      id: spoke
      required property int index
      anchors.centerIn: parent
      width: root.size
      height: root.size
      rotation: index * 45

      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0
        width: Math.max(1.2, root.size * 0.12)
        height: root.size * 0.3
        radius: width / 2
        color: root.color
        opacity: 0.2 + 0.8 * ((spoke.index - root.step + 16) % 8) / 7
      }
    }
  }

  Timer {
    interval: 90
    repeat: true
    running: root.running
    onTriggered: root.step = (root.step + 1) % 8
  }
}
