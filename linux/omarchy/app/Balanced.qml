import QtQuick

// A centred paragraph whose lines come out about as long as each other, as a Mac sets one: it is as narrow as it
// can be without taking another line.
Item {
  id: root

  property string text: ""
  // The most width it may take.
  property real limit: 380
  property real size: 13
  property real leading: 18
  property color color: Look.secondary

  // The width it is set at.
  property real fitted: limit

  // How many lines the words take at a width, breaking between words as the text itself does.
  function linesAt(width, widths, space) {
    var lines = 1
    var used = 0
    for (var i = 0; i < widths.length; i++) {
      const more = used === 0 ? widths[i] : used + space + widths[i]
      if (used > 0 && more > width) {
        lines += 1
        used = widths[i]
      } else {
        used = more
      }
    }
    return lines
  }

  function fit() {
    if (text === "" || limit <= 0) return
    const words = text.split(" ")
    const widths = words.map(function(word) { return measure.advanceWidth(word) })
    const space = measure.advanceWidth(" ")
    const lines = linesAt(limit, widths, space)
    if (lines <= 1) {
      fitted = limit
      return
    }
    var low = 0
    var high = limit
    while (high - low > 1) {
      const middle = Math.floor((low + high) / 2)
      if (linesAt(middle, widths, space) > lines) low = middle
      else high = middle
    }
    // A little room, so the text's own breaking agrees with this one.
    fitted = Math.min(limit, high + 2)
  }

  implicitWidth: limit
  implicitHeight: shown.height
  onTextChanged: fit()
  onLimitChanged: fit()
  Component.onCompleted: fit()

  FontMetrics {
    id: measure
    font.family: Look.family
    font.pixelSize: root.size
    font.weight: Look.regular
  }
  Words {
    id: shown
    anchors.horizontalCenter: parent.horizontalCenter
    width: root.fitted
    horizontalAlignment: Text.AlignHCenter
    text: root.text
    size: root.size
    color: root.color
    wrapMode: Text.Wrap
    elide: Text.ElideNone
    lineHeightMode: Text.FixedHeight
    lineHeight: root.leading
  }
}
