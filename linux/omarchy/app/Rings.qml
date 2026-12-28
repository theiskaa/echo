import QtQuick

// Echo's mark with rings pulsing out of it, shown while it connects (EchoRings on a Mac).
Item {
  id: root

  property real box: 84
  property bool running: visible

  implicitWidth: box
  implicitHeight: box
  width: box
  height: box

  Repeater {
    model: 3
    Rectangle {
      id: ring
      required property int index
      anchors.centerIn: parent
      width: root.box
      height: root.box
      radius: width / 2
      color: "transparent"
      border.width: 2 / Math.max(scale, 0.01)
      border.color: Look.accent
      border.pixelAligned: false
      scale: 0.6
      opacity: 0

      SequentialAnimation {
        running: root.running
        loops: Animation.Infinite
        PauseAnimation { duration: ring.index * 530 }
        ParallelAnimation {
          NumberAnimation {
            target: ring; property: "scale"; from: 0.6; to: 1.35; duration: 1600
            easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0.7, 0.3, 1, 1, 1]
          }
          NumberAnimation {
            target: ring; property: "opacity"; from: 0.55; to: 0; duration: 1600
            easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0.7, 0.3, 1, 1, 1]
          }
        }
        PauseAnimation { duration: (2 - ring.index) * 530 }
      }
    }
  }
  EchoMark {
    anchors.centerIn: parent
    markHeight: 52 * 46 / 100
    color: Look.accent
  }
}
