//@ pragma AppId echo-linux
import QtQuick
import Quickshell
import Quickshell.Io

// Echo's window, as its Mac app has it: the computers at the side, and a card for the one chosen.
ShellRoot {
  id: shell

  // A new copy put in place while this one runs is for the next time it is opened: a computer open now stays open.
  Component.onCompleted: {
    Quickshell.watchFiles = false
    if (!Echo.windowed) Echo.settings = true
  }

  // What puts Echo's window where it belongs on this desktop, when the desktop doesn't by itself.
  readonly property string launcher: Quickshell.env("ECHO_APP") || ""
  // With no window left and no computer open, Echo is over.
  readonly property bool empty: !window.visible && !settingsWindow.visible && Echo.phase !== "open"
  onEmptyChanged: if (empty) ending.restart()
  Timer {
    id: ending
    interval: 500
    onTriggered: if (shell.empty) Qt.quit()
  }
  Binding {
    target: Echo
    property: "watching"
    value: window.visible || settingsWindow.visible
  }
  // The window of a computer being used is kept from being a tile by the same rule as this one, which a desktop
  // reloaded since has forgotten: it is given again as the computer is called, before that window is there.
  Connections {
    target: Echo
    function onPendingChanged() {
      if (Echo.pending && shell.launcher !== "") Quickshell.execDetached([shell.launcher, "--rule"])
    }
  }

  FloatingWindow {
    id: window

    title: "Echo"
    color: Look.ground
    implicitWidth: 1120
    implicitHeight: 728
    minimumSize: Qt.size(480, 360)
    // The computer being used has a window of its own; this one waits behind it.
    visible: Echo.windowed && Echo.phase !== "open"
    // A desktop that tiles takes the window for a tile each time it comes back.
    onVisibleChanged: if (visible && shell.launcher !== "") Quickshell.execDetached([shell.launcher, "--place"])
    // Closed while the settings are open, it leaves them there, as on a Mac. A computer being called hears that this
    // one left before Echo is over.
    onClosed: {
      if (Echo.pending) Echo.cancel()
      Echo.windowed = false
    }

    Item {
      id: stage
      anchors.fill: parent
      focus: true

      // Under 700 wide the sidebar isn't beside the card: it slides over it.
      readonly property bool narrow: width < 700
      property bool wanted: true
      property bool over: false
      readonly property bool beside: !narrow && wanted
      readonly property bool messaging: Echo.pending || Echo.phase === "ended" || Echo.phase === "failed"
      readonly property var mac: Echo.chosen !== "" ? Echo.find(Echo.chosen) : null
      // The computer asked to be forgotten, while the question is up.
      property var forgetting: null
      // A device asks to use this computer, and not through the sheet with the code it scanned. The bar puts the
      // question over the whole screen where there is one; this window asks it only when nothing else does.
      readonly property bool asked: Echo.request !== null && !(Echo.sheet && !Echo.request.code) && !Echo.carded
      // Nobody answered one in time: said for a moment in the question's place.
      readonly property bool lapsed: Echo.lapsed !== null && !Echo.carded
      // The sheet with the code is over this window, and not over the settings.
      readonly property bool sheeted: Echo.sheet && Echo.sheetAt !== "settings"

      onNarrowChanged: over = false

      function act() {
        if (forgetting || asked || lapsed) return
        if (sheeted) sheet.act()
        else if (messaging) message.act()
        else if (mac) page.act()
        else pairing.act()
      }
      function leave() {
        if (forgetting) forgetting = null
        else if (asked) approval.deny()
        else if (sheeted) sheet.leave()
        else if (messaging) message.leave()
        else if (over) over = false
      }
      Keys.onReturnPressed: act()
      Keys.onEnterPressed: act()
      Keys.onEscapePressed: leave()

      // --- The card -----------------------------------------------------------------------------------------------

      Rectangle {
        id: card
        x: stage.beside ? Look.sidebarWidth : Look.cardInset
        y: Look.titleBand
        width: parent.width - x - Look.cardInset
        height: parent.height - y - Look.cardInset
        radius: Look.cardRadius
        color: Look.card
        border.width: 1
        border.color: Look.cardStroke
        border.pixelAligned: false
        Behavior on x { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }

        MessagePage {
          id: message
          anchors.fill: parent
          visible: stage.messaging
        }
        MacPage {
          id: page
          anchors.fill: parent
          visible: !stage.messaging && stage.mac !== null
          mac: stage.mac
          onForgetAsked: stage.forgetting = stage.mac
        }
        PairPage {
          id: pairing
          anchors.fill: parent
          visible: !stage.messaging && stage.mac === null
        }

        Prompt {
          anchors.fill: parent
          visible: stage.forgetting !== null
          title: stage.forgetting ? "Forget " + stage.forgetting.name + "?" : ""
          detail: stage.forgetting
            ? stage.forgetting.name + " may still let this computer open it. To end that too, go to Settings › Devices on "
              + stage.forgetting.name + " and choose Don't Let It Open This Mac."
            : ""
          confirm: "Forget"
          danger: true
          onCancelled: stage.forgetting = null
          onConfirmed: {
            Echo.forget(stage.forgetting)
            stage.forgetting = null
          }
        }
      }

      // --- The band over the card: who is being opened, and the way out -------------------------------------------

      Item {
        id: header
        visible: stage.messaging
        x: stage.beside ? card.x : Math.max(card.x, 14 + 28 + 10)
        width: card.x + card.width - x
        height: Look.titleBand

        Words {
          id: opened
          x: stage.beside ? 14 : 0
          anchors.verticalCenter: parent.verticalCenter
          width: Math.min(implicitWidth, Math.max(0, parent.width - x - 240))
          text: Echo.visit ? Echo.visit.name : ""
          weight: Look.semibold
          elide: Text.ElideMiddle
        }
        StateLine {
          anchors.left: opened.right
          anchors.leftMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          size: 12
          text: Echo.phase === "connecting" ? "Connecting…"
            : Echo.phase === "code" ? "Check the code"
            : Echo.phase === "waiting" ? "Waiting for approval"
            : Echo.phase === "failed" && Echo.failure
              ? ({
                  "unreachable": "Can't reach", "declined": "Not allowed", "ran-out": "Not allowed",
                  "pair-again": "Not paired", "another-key": "Not the paired computer", "codes-differ": "Codes didn't match"
                })[Echo.failure.kind] || "Ended"
            : "Ended"
          dot: Echo.pending ? "waiting" : "ended"
        }
        CapsuleButton {
          visible: Echo.pending
          anchors.right: parent.right
          anchors.rightMargin: 2
          anchors.verticalCenter: parent.verticalCenter
          size: "header"
          kind: "glass"
          text: "Cancel"
          onClicked: Echo.cancel()
        }
      }

      // --- The sidebar ---------------------------------------------------------------------------------------------

      MouseArea {
        anchors.fill: parent
        visible: stage.narrow && stage.over
        onClicked: stage.over = false
      }
      Rectangle {
        id: side
        x: stage.beside || (stage.narrow && stage.over) ? 0 : -width
        width: Look.sidebarWidth
        height: parent.height
        color: stage.narrow ? Look.ground : "transparent"
        visible: x > -width
        Behavior on x { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }

        // Over the card it casts a little shade on it.
        Rectangle {
          visible: stage.narrow
          anchors.left: parent.right
          width: 24
          height: parent.height
          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.22) }
            GradientStop { position: 1; color: "transparent" }
          }
        }

        MouseArea { anchors.fill: parent; visible: stage.narrow }
        Sidebar { anchors.fill: parent }
      }
      GlyphButton {
        x: 14
        y: 12
        glyph: "sidebar"
        glyphSize: 15
        ringed: true
        onClicked: {
          if (stage.narrow) stage.over = !stage.over
          else stage.wanted = !stage.wanted
        }
      }

      // --- What stands over all of it ------------------------------------------------------------------------------

      CodeSheet {
        id: sheet
        anchors.fill: parent
        visible: stage.sheeted
      }

      Item {
        anchors.fill: parent
        visible: stage.asked || stage.lapsed

        Rectangle {
          anchors.fill: parent
          color: Look.scrim
          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
            onWheel: function(wheel) { wheel.accepted = true }
          }
        }
        Rectangle {
          y: Math.min(56, Math.max(8, parent.height - height - 8))
          anchors.horizontalCenter: parent.horizontalCenter
          width: 320
          height: approval.height + 24 + 20
          radius: 30
          color: Look.floating
          border.width: 1
          border.color: Look.floatingStroke
          border.pixelAligned: false

          Approval {
            id: approval
            x: 16
            y: 24
            width: parent.width - 32
            request: stage.asked ? Echo.request : null
            lapsed: stage.lapsed ? Echo.lapsed : null
            onAnswered: function(id, allow) {
              if (allow) Echo.allow(id)
              else Echo.deny(id)
            }
            onStopAsked: Echo.stopSession()
          }
        }
      }
    }
  }

  // The settings: a window of their own, of one size, that comes and goes while Echo's window stays.
  FloatingWindow {
    id: settingsWindow

    title: "Echo Settings"
    color: Look.settingsPage
    implicitWidth: 900
    implicitHeight: 640
    minimumSize: Qt.size(900, 640)
    maximumSize: Qt.size(900, 640)
    visible: false
    onClosed: Echo.settings = false
    // Closed with the code up, the code goes with it.
    onVisibleChanged: if (!visible && Echo.sheet && Echo.sheetAt === "settings") Echo.closeSheet()

    Settings { anchors.fill: parent }
  }
  Connections {
    target: Echo
    function onSettingsChanged() { settingsWindow.visible = Echo.settings }
  }

  IpcHandler {
    target: "app"

    // Whether Echo runs, and whether it has a computer open.
    function present(): string {
      return Echo.phase === "open" ? "open" : "shown"
    }
    // Its window, where it was opened for its settings alone or the window was closed over them.
    function bring(): string {
      Echo.windowed = true
      return "shown"
    }
    function quit(): string {
      if (!Echo.pending) {
        Qt.quit()
        return "closing"
      }
      Echo.cancel()
      Echo.settings = false
      Echo.windowed = false
      return "closing"
    }
    // What the bar's panel asks the window for. A computer is named as the list names it, in base64: a word with a
    // space in it would arrive here as two.
    function visit(id: string): string {
      Echo.openById(Qt.atob(id))
      return "opening"
    }
    function pair(): string {
      Echo.windowed = true
      Echo.settings = false
      Echo.choose("")
      return "pairing"
    }
    function code(): string {
      Echo.settings = false
      Echo.codeOver("window")
      return "code"
    }
    function settings(): string {
      Echo.settings = true
      return "settings"
    }
  }
}
