import QtQuick

// A device drawn large, with a round badge at its corner saying how it stands.
Item {
  id: root

  property string glyph: "laptop"
  // ready (green, a tick), waiting (orange, an exclamation mark), ended (grey), or none. An ended badge may
  // carry its own glyph.
  property string badge: ""
  property string badgeGlyph: ""
  property bool faded: false
  // The smaller figure a message leads with.
  property bool small: false
  // What the badge's ring is cut out of.
  property color ground: Look.card

  readonly property real across: {
    const large = { laptop: 150, desktop: 108, box: 150, phone: 46, tablet: 78 }
    const little = { laptop: 64, desktop: 52, box: 64, phone: 24, tablet: 38 }
    return (root.small ? little : large)[root.glyph] || (root.small ? 64 : 150)
  }
  readonly property real disc: small ? 26 : 28
  // Each badge glyph at the size and weight a Mac's bold symbol has there.
  readonly property var marks: ({
    check: { size: 13, weight: 2.4 }, mark: { size: 15, weight: 2.4 }, stop: { size: 17, weight: 1 },
    cross: { size: 19, weight: 2 }, away: { size: 17, weight: 2.1 }, hand: { size: 12.8, weight: 2 },
    pairing: { size: 17, weight: 1.9 }, people: { size: 17, weight: 1 }
  })
  readonly property real ring: small ? 3 : 4

  implicitWidth: small ? 84 : 150
  implicitHeight: small ? 84 : 112
  width: implicitWidth
  height: implicitHeight

  Icon {
    id: device
    anchors.centerIn: parent
    name: root.glyph
    size: root.across
    color: Look.secondary
    weight: root.small ? 2 : 4
    soft: 0.26
    opacity: root.faded ? 0.5 : 1
    Behavior on opacity { NumberAnimation { duration: Look.stateChange } }
  }
  Rectangle {
    visible: root.badge !== ""
    width: root.disc + root.ring * 2
    height: width
    radius: width / 2
    color: root.ground
    // Where the Mac's symbols put it: at the foot of the device, by its trailing edge.
    x: (root.small ? 67 : 134) - width / 2
    y: (root.small ? 57 : 92) - height / 2

    Rectangle {
      anchors.centerIn: parent
      width: root.disc
      height: root.disc
      radius: width / 2
      color: root.badge === "ready" ? Look.live : root.badge === "waiting" ? Look.waiting : Look.badge

      Icon {
        anchors.centerIn: parent
        name: root.badgeGlyph !== "" ? root.badgeGlyph
          : root.badge === "ready" ? "check" : root.badge === "waiting" ? "mark" : "stop"
        size: (root.marks[name] || root.marks.check).size
        color: root.badge === "waiting" ? Look.ink : "#ffffff"
        weight: (root.marks[name] || root.marks.check).weight
      }
    }
  }
}
