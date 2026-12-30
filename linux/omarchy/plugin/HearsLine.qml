import QtQuick

// Said of a device that hears this computer, beside the button that stops it.
Item {
  height: words.height

  Icon {
    x: (Look.tile - width) / 2
    anchors.verticalCenter: parent.verticalCenter
    name: "sound"
    size: 13
    color: Look.secondary
  }
  Words {
    id: words
    x: Look.tile + 10
    width: parent.width - x
    anchors.verticalCenter: parent.verticalCenter
    text: "Hears this computer"
    size: 11
    color: Look.secondary
  }
}
