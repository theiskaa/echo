import QtQuick

// A pairing code's digits: even figures set wide apart, in two groups of three, as a Mac shows them.
Row {
  id: root

  property string code: ""
  property real size: 28
  // What is added between two figures, and what more stands between the groups.
  readonly property real spread: size * 0.3
  readonly property bool grouped: code.length === 6

  component Figures: Item {
    property string text: ""
    implicitWidth: figures.implicitWidth - root.spread
    implicitHeight: figures.implicitHeight

    Text {
      id: figures
      textFormat: Text.PlainText
      text: parent.text
      color: Look.label
      font.family: Look.family
      font.pixelSize: root.size
      font.weight: Look.semibold
      font.letterSpacing: root.spread
      font.features: { "tnum": 1 }
    }
  }

  spacing: spread + size * 0.41

  Figures { text: root.grouped ? root.code.slice(0, 3) : root.code }
  Figures { visible: root.grouped; text: root.code.slice(3) }
}
