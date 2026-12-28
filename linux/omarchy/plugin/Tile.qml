import QtQuick

// A device's glyph in a quiet circle, as a row leads with.
Item {
  id: root

  property string glyph: "laptop"
  property real side: 28
  property bool dimmed: false
  // A dashed ring and no ground: the row that pairs.
  property bool dashed: false
  property color ink: dimmed ? Look.tertiary : Look.label

  // How wide each glyph is drawn in a tile of 28: the Mac's symbols at 15 points differ this much.
  function across(name) {
    const widths = { laptop: 18.5, desktop: 16, box: 16.5, phone: 8.5, tablet: 11.5, link: 13.5, computers: 17 }
    return (widths[name] || 14) * root.side / 28
  }

  implicitWidth: side
  implicitHeight: side
  width: side
  height: side

  Rectangle {
    anchors.fill: parent
    radius: width / 2
    visible: !root.dashed
    color: Look.fill
  }
  Canvas {
    id: ring
    anchors.fill: parent
    visible: root.dashed
    property color ink: root.ink
    onInkChanged: requestPaint()
    onPaint: {
      const ctx = getContext("2d")
      ctx.reset()
      ctx.strokeStyle = Qt.rgba(ink.r, ink.g, ink.b, ink.a)
      ctx.lineWidth = 1.2
      ctx.setLineDash([3 / 1.2, 2 / 1.2])
      ctx.beginPath()
      ctx.arc(width / 2, height / 2, width / 2 - 0.6, 0, Math.PI * 2)
      ctx.stroke()
    }
  }
  Icon {
    anchors.centerIn: parent
    name: root.glyph
    size: root.across(root.glyph)
    color: root.ink
    weight: root.glyph === "link" ? 1.5 : 1.15
    soft: 0.35
  }
}
