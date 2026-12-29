import QtQuick
import QtQuick.Shapes

// Echo's mark, as its apps draw it (EchoLayout and EchoMark in Sources/EchoUI):
// this computer as a disc in front, a device as a ring behind it, with a clean
// gap between. Filled, the ring is a second disc. One colour, as a glyph.
Item {
  id: root

  property color color: "white"
  // Whether the ring is filled in.
  property bool filled: false
  // The mark's height; its width follows from it.
  property real markHeight: 12

  // Echo's geometry, in a square of 100 of which the mark covers 68 by 46 in
  // the middle: where the two centres are, the disc's radius, the radius
  // cleared round the disc in front, and the ring's radius and line.
  readonly property real boxWidth: 68
  readonly property real boxHeight: 46
  readonly property real frontX: 39
  readonly property real behindX: 61
  readonly property real middleY: 50
  readonly property real disc: 22
  readonly property real gap: 27
  readonly property real ring: 18.75
  readonly property real ringWidth: 6.5

  readonly property real unit: markHeight / boxHeight

  // Where a circle of radius r round the centre behind meets the gap's edge:
  // how far right of the centre in front, and how far above and below the middle.
  function meets(r) {
    var between = behindX - frontX
    var along = (between * between + gap * gap - r * r) / (2 * between)
    return { x: frontX + along, y: Math.sqrt(gap * gap - along * along) }
  }

  // A point of the square, in the item.
  function at(x, y) {
    return ((x - (100 - boxWidth) / 2) * unit).toFixed(3) + " " + ((y - (100 - boxHeight) / 2) * unit).toFixed(3)
  }

  // An arc to a point: its radius, whether it is the longer way round, whether it turns clockwise.
  function arc(r, longer, clockwise, x, y) {
    var radius = (r * unit).toFixed(3)
    return "A " + radius + " " + radius + " 0 " + (longer ? 1 : 0) + " " + (clockwise ? 1 : 0) + " " + at(x, y) + " "
  }

  // What is behind, less the gap: a disc, or a ring, with a bite out of its left.
  readonly property string behindPath: {
    var outside = filled ? disc : ring + ringWidth / 2
    var outer = meets(outside)
    var path = "M " + at(outer.x, middleY - outer.y) + " "
      + arc(outside, outer.x < behindX, true, outer.x, middleY + outer.y)
    if (filled) return path + arc(gap, false, false, outer.x, middleY - outer.y) + "Z"
    var inside = ring - ringWidth / 2
    var inner = meets(inside)
    return path + arc(gap, false, false, inner.x, middleY + inner.y)
      + arc(inside, inner.x < behindX, false, inner.x, middleY - inner.y)
      + arc(gap, false, false, outer.x, middleY - outer.y) + "Z"
  }

  readonly property string frontPath: "M " + at(frontX - disc, middleY) + " "
    + arc(disc, false, true, frontX + disc, middleY) + arc(disc, false, true, frontX - disc, middleY) + "Z"

  implicitWidth: markHeight * boxWidth / boxHeight
  implicitHeight: markHeight
  width: implicitWidth
  height: implicitHeight

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      fillColor: root.color
      strokeColor: "transparent"
      strokeWidth: -1
      PathSvg { path: root.behindPath }
    }
    ShapePath {
      fillColor: root.color
      strokeColor: "transparent"
      strokeWidth: -1
      PathSvg { path: root.frontPath }
    }
  }
}
