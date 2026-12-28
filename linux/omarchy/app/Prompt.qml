import QtQuick

// A question over the card, with two answers: the card dims under it.
Item {
  id: root

  property string title: ""
  property string detail: ""
  property string confirm: "OK"
  property string cancel: "Cancel"
  // The confirming answer can't be taken back.
  property bool danger: false
  property real corner: Look.cardRadius

  signal confirmed()
  signal cancelled()

  Rectangle {
    anchors.fill: parent
    radius: root.corner
    color: Look.scrim
    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.AllButtons
      onClicked: root.cancelled()
      onWheel: function(wheel) { wheel.accepted = true }
    }
  }
  Rectangle {
    y: Math.min(70, Math.max(8, parent.height - height - 8))
    anchors.horizontalCenter: parent.horizontalCenter
    width: Math.min(320, parent.width - 16)
    height: words.height + 40
    radius: 22
    color: Look.floating
    border.width: 1
    border.color: Look.floatingStroke
    border.pixelAligned: false

    MouseArea { anchors.fill: parent }
    Column {
      id: words
      x: 20
      y: 20
      width: parent.width - 40
      spacing: 12

      Column {
        width: parent.width
        spacing: 4

        Words {
          width: parent.width
          text: root.title
          size: 15
          weight: Look.semibold
          wrapMode: Text.Wrap
          elide: Text.ElideNone
        }
        Words {
          visible: root.detail !== ""
          width: parent.width
          text: root.detail
          size: 12
          color: Look.secondary
          wrapMode: Text.Wrap
          elide: Text.ElideNone
          lineHeightMode: Text.FixedHeight
          lineHeight: 16
        }
      }
      Row {
        width: parent.width
        spacing: 8

        CapsuleButton {
          width: (parent.width - 8) / 2
          size: "large"
          kind: "quiet"
          text: root.cancel
          onClicked: root.cancelled()
        }
        CapsuleButton {
          width: (parent.width - 8) / 2
          size: "large"
          kind: root.danger ? "danger" : "quietDefault"
          text: root.confirm
          onClicked: root.confirmed()
        }
      }
    }
  }
}
