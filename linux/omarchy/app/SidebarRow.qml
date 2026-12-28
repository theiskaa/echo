import QtQuick

// A row of the sidebar: a capsule that lights under the pointer and holds its ground while chosen.
Item {
  id: root

  property bool chosen: false
  default property alias content: holder.data

  signal clicked()
  signal doubleClicked()

  implicitHeight: Look.rowHeight
  height: Look.rowHeight

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: root.chosen ? Look.selection : area.pressed ? Look.controlPressed : area.containsMouse ? Look.rowHover : "transparent"
    border.width: root.chosen ? 1 : 0
    border.color: Look.selectionStroke
    border.pixelAligned: false
  }
  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    onClicked: root.clicked()
    onDoubleClicked: root.doubleClicked()
  }
  Item {
    id: holder
    anchors.fill: parent
    anchors.leftMargin: Look.sidebarInset
    anchors.rightMargin: Look.sidebarInset
  }
}
