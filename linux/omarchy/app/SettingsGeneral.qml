import QtQuick
import QtQuick.Shapes

// The settings' general page: which Echo this is, and the colour that says a device is using this computer.
Column {
  id: root

  readonly property var names: ({
    system: "Omarchy", blue: "Blue", purple: "Purple", pink: "Pink", red: "Red", orange: "Orange", yellow: "Yellow",
    green: "Green", graphite: "Graphite"
  })

  // A drawing of a place the colour shows in, with that place's name under it.
  component Drawing: Item {
    id: drawing

    property string name: ""
    default property alias drawn: box.data

    height: 62 + 7 + 13

    Item {
      id: box
      width: parent.width
      height: 62
    }
    Words {
      y: 69
      width: parent.width
      horizontalAlignment: Text.AlignHCenter
      text: drawing.name
      size: 10.5
      color: Look.secondary
    }
  }

  spacing: 28

  Rectangle {
    width: parent.width
    height: 58
    radius: 11
    color: Look.settingsGroup

    // Echo's own icon.
    Rectangle {
      id: icon
      x: 12
      anchors.verticalCenter: parent.verticalCenter
      width: 34
      height: 34
      radius: 8
      gradient: Gradient {
        GradientStop { position: 0; color: "#ffffff" }
        GradientStop { position: 1; color: "#e9e9ee" }
      }
      EchoMark {
        anchors.centerIn: parent
        markHeight: 14
        color: Look.ink
      }
    }
    Column {
      anchors.left: icon.right
      anchors.leftMargin: 11
      anchors.verticalCenter: parent.verticalCenter
      spacing: 1

      Words {
        text: Echo.version !== "" ? "Echo " + Echo.version : "Echo"
        size: 13.5
        weight: Look.semibold
      }
      Words {
        text: "No account and no servers."
        size: 11.5
        color: Look.secondary
      }
    }
  }

  Column {
    width: parent.width
    spacing: 9

    Words {
      x: 12
      text: "Status Color"
      size: 13.5
      weight: Look.bold
    }
    Rectangle {
      width: parent.width
      height: parts.height + 28
      radius: 11
      color: Look.settingsGroup

      Column {
        id: parts
        x: 14
        y: 14
        width: parent.width - 28
        spacing: 14

        Rectangle {
          width: parent.width
          height: 18 + 82 + 18
          radius: 8
          color: Look.settingsPage

          Row {
            y: 18
            width: parent.width

            Drawing {
              width: parent.width / 2
              name: "Bar"

              Rectangle {
                anchors.centerIn: parent
                width: bar.width + 20
                height: 26
                radius: 7
                color: Look.fill

                Row {
                  id: bar
                  anchors.centerIn: parent
                  spacing: 8

                  Repeater {
                    model: [18, 26, 14]
                    Rectangle {
                      required property real modelData
                      anchors.verticalCenter: parent.verticalCenter
                      width: modelData
                      height: 5
                      radius: 2.5
                      color: Look.tertiary
                    }
                  }
                  Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: barMark.width + 12
                    height: 18
                    radius: 9
                    color: Look.status
                    EchoMark {
                      id: barMark
                      anchors.centerIn: parent
                      markHeight: 12
                      filled: true
                      color: Look.statusInk
                    }
                  }
                  Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6
                    height: 6
                    radius: 3
                    color: Look.tertiary
                  }
                }
              }
            }
            Drawing {
              width: parent.width / 2
              name: "Who is using this computer"

              Rectangle {
                anchors.centerIn: parent
                width: using.width + 16
                height: 34
                radius: 8
                color: Look.statusSoft

                Row {
                  id: using
                  anchors.centerIn: parent
                  spacing: 7

                  Rectangle {
                    width: 24
                    height: 24
                    radius: 6
                    color: Look.status
                    Icon {
                      anchors.centerIn: parent
                      name: "phone"
                      size: 8.5
                      color: Look.statusInk
                      weight: 1.2
                      soft: 0.35
                    }
                  }
                  Words {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "iPhone"
                    size: 11
                    weight: Look.medium
                  }
                }
              }
            }
          }
        }

        Row {
          width: parent.width

          Repeater {
            model: Look.statusKeys

            Item {
              id: choice

              required property string modelData
              readonly property bool chosen: Look.statusChoice === modelData
              readonly property color colour: Look.statusOf(modelData)

              width: parts.width / Look.statusKeys.length
              height: 52 + 6 + 13

              Item {
                id: room
                anchors.horizontalCenter: parent.horizontalCenter
                width: 52
                height: 52

                Rectangle {
                  visible: choice.chosen
                  anchors.fill: parent
                  radius: 15
                  color: "transparent"
                  border.width: 2
                  border.color: Look.accent
                }
                Rectangle {
                  visible: choice.modelData !== "system"
                  anchors.centerIn: parent
                  width: 44
                  height: 44
                  radius: 11
                  color: choice.colour
                }
                // Every colour, turning round: the one the Omarchy theme gives.
                Shape {
                  visible: choice.modelData === "system"
                  anchors.centerIn: parent
                  width: 44
                  height: 44
                  preferredRendererType: Shape.CurveRenderer

                  ShapePath {
                    strokeColor: "transparent"
                    strokeWidth: 0
                    fillGradient: ConicalGradient {
                      centerX: 22
                      centerY: 22
                      angle: 0
                      GradientStop { position: 0; color: Look.statusOf("blue") }
                      GradientStop { position: 1 / 7; color: Look.statusOf("green") }
                      GradientStop { position: 2 / 7; color: Look.statusOf("yellow") }
                      GradientStop { position: 3 / 7; color: Look.statusOf("orange") }
                      GradientStop { position: 4 / 7; color: Look.statusOf("red") }
                      GradientStop { position: 5 / 7; color: Look.statusOf("pink") }
                      GradientStop { position: 6 / 7; color: Look.statusOf("purple") }
                      GradientStop { position: 1; color: Look.statusOf("blue") }
                    }
                    PathRectangle { width: 44; height: 44; radius: 11 }
                  }
                }
                Rectangle {
                  anchors.centerIn: parent
                  width: 44
                  height: 44
                  radius: 11
                  color: "transparent"
                  border.width: Look.hairline
                  border.color: Look.controlStroke
                  border.pixelAligned: false
                }
                EchoMark {
                  anchors.centerIn: parent
                  markHeight: 15
                  filled: true
                  color: choice.modelData === "system" ? "#ffffff" : Look.inkOn(choice.colour)
                }
                MouseArea {
                  anchors.fill: parent
                  onClicked: Look.chooseStatus(choice.modelData)
                }
              }
              Words {
                y: 58
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.names[choice.modelData] || ""
                size: 10.5
                weight: choice.chosen ? Look.semibold : Look.regular
                color: choice.chosen ? Look.label : Look.secondary
              }
            }
          }
        }
      }
    }
    Words {
      x: 12
      width: parent.width - 24
      text: "Omarchy is the accent of the theme this computer has on, and changes with it."
      size: 11.5
      color: Look.secondary
      wrapMode: Text.Wrap
      elide: Text.ElideNone
    }
  }
}
