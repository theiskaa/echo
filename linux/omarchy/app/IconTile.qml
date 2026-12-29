import QtQuick
import QtQuick.Effects

// A section's icon, as the Mac's settings draw theirs: a white glyph on a rounded tile of two colours, lit from
// above, with a rim that is light at the top and shaded at the foot.
Item {
  id: root

  property real side: 20
  property string glyph: ""
  // The tile's colour at the top and at the foot.
  property color from: "#a9b0b9"
  property color to: "#7a818b"
  // The glyph's width, and how thick its lines are.
  property real glyphSize: side * 0.62
  property real weight: 1.2

  readonly property real corner: side * 0.2237
  readonly property real rim: Math.max(0.5, side * 0.03)

  implicitWidth: side
  implicitHeight: side
  width: side
  height: side

  RectangularShadow {
    anchors.fill: parent
    offset.y: root.side * 0.02
    radius: root.corner
    blur: root.side * 0.07
    color: Look.either(Look.black(0.45), Look.black(0.16))
  }
  Rectangle {
    anchors.fill: parent
    radius: root.corner
    gradient: Gradient {
      GradientStop { position: 0; color: root.from }
      GradientStop { position: 1; color: root.to }
    }
  }
  Rectangle {
    anchors.fill: parent
    radius: root.corner
    gradient: Gradient {
      GradientStop { position: 0; color: Look.white(0.16) }
      GradientStop { position: 0.55; color: "transparent" }
    }
  }
  Item {
    width: parent.width
    height: parent.height * 0.42
    clip: true
    Rectangle {
      width: root.side
      height: root.side
      radius: root.corner
      color: "transparent"
      border.width: root.rim
      border.color: Look.either(Look.white(0.3), Look.white(0.26))
      border.pixelAligned: false
    }
  }
  Item {
    y: parent.height * 0.7
    width: parent.width
    height: parent.height * 0.3
    clip: true
    Rectangle {
      y: -parent.y
      width: root.side
      height: root.side
      radius: root.corner
      color: "transparent"
      border.width: root.rim
      border.color: Look.either(Look.black(0.18), Look.black(0.12))
      border.pixelAligned: false
    }
  }
  Icon {
    anchors.centerIn: parent
    name: root.glyph
    size: root.glyphSize
    color: "#ffffff"
    weight: root.weight
    soft: 0.4
  }
}
