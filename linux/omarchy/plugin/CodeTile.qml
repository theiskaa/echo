import QtQuick

// The code a phone scans, on its tile, drawn as Echo's Mac app draws it: a dot for each dark module, a ring round
// a disc for each of the three corner marks, and Echo's mark in a circle cleared in the middle.
Item {
  id: root

  // The code's rows, each a string of 1s and 0s; none draws a faint pattern that only looks like a code.
  property var rows: []
  // A wheel in the middle of the faint pattern: the code is on its way.
  property bool busy: false
  // The faint pattern alone, with no edge round it.
  property bool bare: false

  readonly property bool ghost: rows.length === 0
  readonly property int side: ghost ? 49 : rows.length
  // Laid out on a tile of 320, shown at 220.
  readonly property real module: Math.ceil(220 / side)
  readonly property real margin: Math.floor((320 - module * side) / 2)
  readonly property int middle: Math.floor(side / 2)
  readonly property real markRadius: clearing(side)
  readonly property var dots: ghost ? pattern() : darks()
  readonly property color ink: ghost ? Look.label : "#121319"

  function cleared(side, radius) {
    const mid = Math.floor(side / 2)
    let count = 0
    for (let row = 0; row < side; row++) {
      for (let column = 0; column < side; column++) if (Math.hypot(column - mid, row - mid) <= radius) count++
    }
    return count
  }
  // The largest circle that hides no more of the code than it can lose and still be read.
  function clearing(side) {
    const most = Math.floor(0.07 * side * side)
    let radius = 1
    while (cleared(side, radius + 0.25) <= most) radius += 0.25
    return radius
  }
  function hidden(row, column) {
    const far = side - 7
    if ((row < 7 && column < 7) || (row < 7 && column >= far) || (row >= far && column < 7)) return true
    return Math.hypot(column - middle, row - middle) <= markRadius
  }
  function darks() {
    const found = []
    for (let row = 0; row < side; row++) {
      const line = rows[row] || ""
      for (let column = 0; column < side; column++) {
        if (line.charAt(column) === "1" && !hidden(row, column)) found.push(Qt.point(column, row))
      }
    }
    return found
  }
  // Dots that say nothing, the same each time.
  function pattern() {
    const found = []
    let seed = 7
    for (let row = 0; row < side; row++) {
      for (let column = 0; column < side; column++) {
        seed = (seed * 48271) % 2147483647
        if (seed % 100 < 47 && !hidden(row, column)) found.push(Qt.point(column, row))
      }
    }
    return found
  }

  implicitWidth: 220
  implicitHeight: 220
  width: 220
  height: 220

  Rectangle {
    anchors.fill: parent
    radius: 14
    color: root.ghost ? "transparent" : "#ffffff"
    border.width: root.ghost && !root.bare ? 1 : 0
    border.color: Look.groupStroke
    border.pixelAligned: false
  }

  Item {
    width: 320
    height: 320
    scale: 220 / 320
    transformOrigin: Item.TopLeft
    opacity: root.ghost ? 0.14 : 1

    Repeater {
      model: root.dots
      Rectangle {
        required property point modelData
        x: root.margin + modelData.x * root.module + root.module * 0.05
        y: root.margin + modelData.y * root.module + root.module * 0.05
        width: root.module * 0.9
        height: width
        radius: width / 2
        color: root.ink
      }
    }
    Repeater {
      model: [Qt.point(0, 0), Qt.point(root.side - 7, 0), Qt.point(0, root.side - 7)]
      Rectangle {
        required property point modelData
        x: root.margin + modelData.x * root.module
        y: root.margin + modelData.y * root.module
        width: root.module * 7
        height: width
        radius: width / 2
        color: "transparent"
        border.width: root.module
        border.color: root.ink
        border.pixelAligned: false

        Rectangle {
          anchors.centerIn: parent
          width: root.module * 3
          height: width
          radius: width / 2
          color: root.ink
        }
      }
    }
    EchoMark {
      visible: !root.busy
      x: root.margin + (root.middle + 0.5) * root.module - width / 2
      y: root.margin + (root.middle + 0.5) * root.module - height / 2
      filled: false
      color: root.ink
      markHeight: root.markRadius * 2 * root.module * 1.08 * 0.46
    }
  }
  Spinner {
    visible: root.busy
    anchors.centerIn: parent
    size: 16
  }
}
