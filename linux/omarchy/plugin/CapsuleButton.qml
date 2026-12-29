import QtQuick

// Echo's button: a capsule with one line in it. Sizes and kinds are its Mac app's (CapsuleButtonStyle).
Item {
  id: root

  property string text: ""
  // plain, primary, quiet, quietDefault, glass (a control on the title band), or danger.
  property string kind: "plain"
  // small (24 high), large (28), page (38) or header (32).
  property string size: "small"
  // A glyph before the words, one after them, and a wheel in the first one's place.
  property string glyph: ""
  property string trailingGlyph: ""
  property bool busy: false
  property real minimumWidth: size === "page" ? 180 : 0
  property bool held: area.pressed && area.containsMouse

  signal clicked()

  readonly property real tall: size === "page" ? 38 : size === "large" ? 28 : size === "header" ? 32 : 24
  readonly property real side: size === "page" ? 24 : size === "large" ? 18 : size === "header" ? 14 : 12
  readonly property real letters: size === "page" ? 14 : size === "large" ? 13 : 12
  readonly property bool strong: size === "page" || kind === "quietDefault"
  readonly property color inkColor: kind === "primary" || kind === "danger" ? Look.overAccent : kind === "quietDefault" ? Look.accent : Look.label

  implicitHeight: tall
  implicitWidth: Math.max(minimumWidth, Math.ceil(row.implicitWidth) + side * 2)
  opacity: enabled ? 1 : 0.4
  Behavior on opacity { NumberAnimation { duration: Look.crossFade } }

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: root.kind === "primary" ? Look.accent
      : root.kind === "danger" ? Look.destructive
      : root.kind === "quiet" ? (root.held ? Look.fillPressed : Look.fill)
      : root.kind === "quietDefault" ? (root.held ? Look.accentHeld : Look.accentSoft)
      : root.kind === "glass" ? Look.glass
      : Look.segment
    border.width: root.kind === "plain" || root.kind === "glass" ? 1 : 0
    border.color: root.kind === "glass" ? Look.glassStroke : Look.controlStroke
    border.pixelAligned: false

    // Pressed: a plain one darkens under a wash, a filled one loses a little light.
    Rectangle {
      anchors.fill: parent
      radius: height / 2
      visible: root.held && (root.kind === "plain" || root.kind === "glass" || root.kind === "primary" || root.kind === "danger")
      color: root.kind === "primary" || root.kind === "danger" ? Qt.rgba(0, 0, 0, 0.08) : Look.fillPressed
    }
  }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: root.size === "page" ? 6 : 5

    Item {
      visible: root.glyph !== "" || root.busy
      anchors.verticalCenter: parent.verticalCenter
      width: root.letters
      height: root.letters
      Icon {
        anchors.centerIn: parent
        visible: !root.busy
        name: root.glyph
        size: root.letters
        color: root.inkColor
        weight: root.strong ? 1.7 : 1.4
      }
      Spinner {
        anchors.centerIn: parent
        visible: root.busy
        size: root.letters
        color: root.inkColor
      }
    }
    Words {
      anchors.verticalCenter: parent.verticalCenter
      text: root.text
      size: root.letters
      weight: root.strong ? Look.semibold : Look.medium
      color: root.inkColor
    }
    Icon {
      visible: root.trailingGlyph !== ""
      anchors.verticalCenter: parent.verticalCenter
      name: root.trailingGlyph
      size: root.letters
      color: root.inkColor
      weight: root.strong ? 1.7 : 1.4
    }
  }

  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    onClicked: root.clicked()
  }
}
