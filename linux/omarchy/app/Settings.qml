import QtQuick
import QtQuick.Effects

// Echo's settings, as its Mac app has them: this computer and the sections at the side, and the page of the one
// chosen, with the steps back and forward over it.
Item {
  id: root

  // "here" (this computer), "general" or "devices".
  property string page: "here"
  // The pages gone through, and where in them this one is.
  property var steps: ["here"]
  property int at: 0
  // The device whose menu is up, and the corner the menu hangs from.
  property var menuFor: null
  property point menuAt: Qt.point(0, 0)
  // The device asked not to be let in any more, while the question is up.
  property var parting: null

  readonly property bool sheeted: Echo.sheet && Echo.sheetAt === "settings"
  readonly property string title: page === "general" ? "General" : page === "devices" ? "Devices" : Echo.here

  function go(to) {
    if (to === page) return
    steps = steps.slice(0, at + 1).concat([to])
    at = steps.length - 1
    page = to
  }
  function step(by) {
    var to = at + by
    if (to < 0 || to >= steps.length) return
    at = to
    page = steps[to]
  }
  onPageChanged: {
    menuFor = null
    scroll.contentY = 0
  }

  function act() {
    if (menuFor || parting) return
    if (sheeted) sheet.act()
  }
  function leave() {
    if (menuFor) menuFor = null
    else if (parting) parting = null
    else if (sheeted) sheet.leave()
  }
  focus: true
  Keys.onReturnPressed: act()
  Keys.onEnterPressed: act()
  Keys.onEscapePressed: leave()

  // A section's row at the side.
  component Section: Item {
    id: section

    property string title: ""
    property string glyph: ""
    property real glyphSize: 12
    property color from: "#a9b0b9"
    property color to: "#7a818b"
    property bool chosen: false

    signal clicked()

    width: parent ? parent.width : 0
    height: 30

    Rectangle {
      anchors.fill: parent
      radius: 7
      color: section.chosen ? Look.settingsChosen : sectionArea.containsMouse ? Look.rowHover : "transparent"
    }
    IconTile {
      x: 10
      anchors.verticalCenter: parent.verticalCenter
      side: 20
      glyph: section.glyph
      glyphSize: section.glyphSize
      from: section.from
      to: section.to
    }
    Words {
      x: 38
      width: parent.width - x - 10
      anchors.verticalCenter: parent.verticalCenter
      text: section.title
      size: 13.5
      weight: section.chosen ? Look.semibold : Look.regular
    }
    MouseArea {
      id: sectionArea
      anchors.fill: parent
      hoverEnabled: true
      onClicked: section.clicked()
    }
  }

  // A step back or forward: a chevron, faint where there is nowhere to go.
  component Step: Item {
    id: stepper

    property string glyph: "back"
    property bool can: false

    signal clicked()

    width: 36
    height: 34

    Icon {
      anchors.centerIn: parent
      name: stepper.glyph
      size: 7.5
      color: stepper.can ? Look.label : Look.tertiary
      weight: 2
      opacity: stepArea.pressed && stepper.can ? 0.6 : 1
    }
    MouseArea {
      id: stepArea
      anchors.fill: parent
      onClicked: if (stepper.can) stepper.clicked()
    }
  }

  // A line of a device's menu, ticked where it is something that is on.
  component Choice: Item {
    id: choice

    property string text: ""
    property color color: Look.label
    property bool on: false
    readonly property real wanted: 24 + Math.ceil(choiceWords.implicitWidth) + 12

    signal clicked()

    width: parent ? parent.width : 0
    height: 24
    opacity: enabled ? 1 : 0.4

    Rectangle {
      anchors.fill: parent
      radius: 6
      color: choiceArea.containsMouse ? Look.fill : "transparent"
    }
    Icon {
      x: 8
      anchors.verticalCenter: parent.verticalCenter
      visible: choice.on
      name: "check"
      size: 10
      color: choice.color
      weight: 1.6
    }
    Words {
      id: choiceWords
      x: 24
      anchors.verticalCenter: parent.verticalCenter
      text: choice.text
      color: choice.color
    }
    MouseArea {
      id: choiceArea
      anchors.fill: parent
      hoverEnabled: true
      onClicked: choice.clicked()
    }
  }

  // --- The side ----------------------------------------------------------------------------------------------------

  Rectangle {
    id: side
    width: Look.sidebarWidth
    height: parent.height
    color: Look.settingsSidebar

    Column {
      x: Look.sidebarInset
      y: Look.sidebarInset
      width: parent.width - Look.sidebarInset * 2
      spacing: 2

      Rectangle {
        width: parent.width
        height: Math.max(52, hereWords.height + 16)
        radius: 11
        color: root.page === "here" ? Look.settingsChosen : Look.settingsHere

        MouseArea {
          anchors.fill: parent
          onClicked: root.go("here")
        }
        Item {
          x: 10
          width: 32
          height: parent.height

          Icon {
            anchors.centerIn: parent
            name: Echo.hereGlyph
            size: Echo.hereGlyph === "laptop" ? 31 : 26
            color: Echo.shared ? Look.label : Look.tertiary
            weight: 1.5
            soft: 0.3
          }
        }
        Column {
          id: hereWords
          x: 48
          width: share.x - 8 - x
          anchors.verticalCenter: parent.verticalCenter
          spacing: 1

          Words {
            width: parent.width
            text: Echo.here
            weight: Look.semibold
            wrapMode: Text.Wrap
            maximumLineCount: 2
          }
          StateLine {
            limit: parent.width
            text: Echo.shared ? "Shared" : Echo.stuck !== "" ? "Problem" : "Not shared"
            dot: !Echo.shared && Echo.stuck !== "" ? "waiting" : ""
          }
        }
        EchoSwitch {
          id: share
          anchors.right: parent.right
          anchors.rightMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          checked: Echo.turning ? Echo.wanted : Echo.shared
          busy: Echo.turning
          onAsked: function(on) { Echo.share(on) }
        }
      }

      Item { width: 1; height: 10 }

      Section {
        title: "General"
        glyph: "gearfill"
        glyphSize: 13
        chosen: root.page === "general"
        onClicked: root.go("general")
      }
      Section {
        title: "Devices"
        glyph: "computers"
        glyphSize: 13.5
        from: "#4aa8ff"
        to: "#0e6cf2"
        chosen: root.page === "devices"
        onClicked: root.go("devices")
      }
    }
  }

  // --- The page ----------------------------------------------------------------------------------------------------

  Flickable {
    id: scroll
    x: side.width
    y: Look.titleBand
    width: parent.width - x
    height: parent.height - y
    contentWidth: width
    contentHeight: pages.height + 12 + 20
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    Item {
      id: pages
      x: 20
      y: 12
      width: parent.width - 40
      height: root.page === "general" ? general.height : root.page === "devices" ? devices.height : here.height

      SettingsHere {
        id: here
        visible: root.page === "here"
        width: parent.width
        onCodeAsked: Echo.codeOver("settings")
        // The other computers are in Echo's window: the settings step aside for it.
        onFindAsked: {
          Echo.choose("")
          Echo.windowed = true
          Echo.settings = false
        }
      }
      SettingsGeneral {
        id: general
        visible: root.page === "general"
        width: parent.width
      }
      SettingsDevices {
        id: devices
        visible: root.page === "devices"
        width: parent.width
        onCodeAsked: Echo.codeOver("settings")
        onMoreAsked: function(device, from) {
          var corner = from.mapToItem(root, from.width, from.height + 6)
          root.menuAt = Qt.point(corner.x, corner.y)
          root.menuFor = device
        }
      }
    }
  }

  Item {
    x: side.width
    width: parent.width - x
    height: Look.titleBand

    Rectangle {
      x: 8
      y: 9
      width: 73
      height: 34
      radius: 17
      color: Look.settingsSteps
      border.width: Look.hairline
      border.color: Look.groupStroke
      border.pixelAligned: false

      Step {
        can: root.at > 0
        onClicked: root.step(-1)
      }
      Rectangle {
        x: 36
        anchors.verticalCenter: parent.verticalCenter
        width: 1
        height: 18
        color: Look.divider
      }
      Step {
        x: 37
        glyph: "forward"
        can: root.at < root.steps.length - 1
        onClicked: root.step(1)
      }
    }
    Words {
      x: 97
      width: parent.width - x - 20
      anchors.verticalCenter: parent.verticalCenter
      text: root.title
      size: 15
      weight: Look.bold
    }
  }

  // --- What stands over it -----------------------------------------------------------------------------------------

  // A device's menu.
  Item {
    anchors.fill: parent
    visible: root.menuFor !== null

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: root.menuFor = null
      onWheel: function(wheel) { wheel.accepted = true }
    }
    RectangularShadow {
      anchors.fill: menu
      offset.y: 6
      radius: menu.radius
      blur: 24
      color: Look.shadow
    }
    Rectangle {
      id: menu
      x: Math.max(8, Math.min(root.width - width - 8, root.menuAt.x - width))
      y: Math.min(root.height - height - 8, root.menuAt.y)
      width: dont.wanted + 10
      height: choices.height + 10
      radius: 10
      color: Look.floating
      border.width: 1
      border.color: Look.floatingStroke
      border.pixelAligned: false

      Column {
        id: choices
        x: 5
        y: 5
        width: parent.width - 10

        Choice {
          text: "Sound"
          on: root.menuFor !== null && root.menuFor.hear === true
          enabled: on || Echo.session === null
          onClicked: {
            Echo.letHear(root.menuFor.key, !on)
            root.menuFor = null
          }
        }
        Choice {
          text: "Unlock"
          on: root.menuFor !== null && root.menuFor.unlock === true
          enabled: on || Echo.session === null
          onClicked: {
            Echo.letUnlock(root.menuFor.key, !on)
            root.menuFor = null
          }
        }
        Item {
          width: parent.width
          height: 9

          Rectangle {
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 16
            height: 1
            color: Look.divider
          }
        }
        Choice {
          id: dont
          text: "Don't Let It Open This Computer…"
          color: Look.destructive
          onClicked: {
            root.parting = root.menuFor
            root.menuFor = null
          }
        }
      }
    }
  }

  Prompt {
    anchors.fill: parent
    visible: root.parting !== null
    corner: 0
    title: root.parting ? "Don't let " + root.parting.name + " open this computer?" : ""
    detail: "It has to ask again, and be allowed here, before it opens this computer."
    confirm: "Don't Let It"
    danger: true
    onCancelled: root.parting = null
    onConfirmed: {
      Echo.forgetDevice(root.parting.key)
      root.parting = null
    }
  }

  CodeSheet {
    id: sheet
    anchors.fill: parent
    visible: root.sheeted
  }
}
