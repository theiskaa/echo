import QtQuick

// The switch, as macOS draws it now: a track 44 by 20 with a wide white knob. It shows what it is told; a click
// asks for the other state, and the switch moves when that state arrives.
Item {
  id: root

  property bool checked: false
  // Asked for and not there yet.
  property bool busy: false

  signal asked(bool on)

  implicitWidth: 44
  implicitHeight: 20
  width: 44
  height: 20
  opacity: enabled ? 1 : 0.4

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: root.checked ? Look.accent : Look.switchOff
    Behavior on color { ColorAnimation { duration: Look.panelChange } }
  }
  Rectangle {
    y: 2
    x: root.checked ? root.width - width - 2 : 2
    width: area.pressed ? 29 : 26
    height: 16
    radius: 8
    color: "#ffffff"
    Behavior on x { NumberAnimation { duration: Look.panelChange; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.strong } }
    Behavior on width { NumberAnimation { duration: Look.pressRelease } }
  }
  MouseArea {
    id: area
    anchors.fill: parent
    anchors.margins: -6
    onClicked: if (!root.busy) root.asked(!root.checked)
  }
}
