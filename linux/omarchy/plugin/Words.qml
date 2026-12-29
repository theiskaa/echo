import QtQuick

// A line of text in Echo's face. Its size is in points, as its Mac app gives them.
Text {
  property real size: 13
  property int weight: Look.regular

  color: Look.label
  textFormat: Text.PlainText
  elide: Text.ElideRight
  font.family: Look.family
  font.pixelSize: size
  font.weight: weight
}
