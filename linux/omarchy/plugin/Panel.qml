import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Echo in the bar: its mark, and under it the panel Echo has in a Mac's menu bar. The switch that shares this
// computer, the device using it and the way to stop it, the computers this one opens, and the ways into Echo's
// window. It turns into the code an iPhone or iPad scans when that is asked for, and by itself while no device is
// allowed yet. A device that asks to connect is put to the person over the whole screen, as on a Mac: the panel
// has no part in that.
// What this computer shares comes from `echo-linux host watch`, which runs for as long as this is loaded: it
// prints a line each time that changes, and does each thing written to it. The computers come from
// `echo-linux list --json`, run as the panel opens.
Panel {
  id: root
  moduleName: "insanearts.echo"

  readonly property string command: String(setting("command", "") || Quickshell.env("HOME") + "/.local/bin/echo-linux")
  readonly property int port: Number(setting("port", 7678))
  // What opens Echo's window.
  readonly property string launcher: String(setting("launcher", "") || Quickshell.env("HOME") + "/.local/bin/echo-app")

  // What Echo last said; null while it isn't sharing this computer.
  property var st: null
  readonly property var request: st && st.request ? st.request : null
  readonly property var session: st && st.session ? st.session : null
  readonly property var pairing: st && st.pairing ? st.pairing : null
  readonly property var devices: st && st.devices ? st.devices : []
  readonly property var addresses: st && st.addresses ? st.addresses : []
  onStChanged: {
    if (st) startProblem = ""
    else adding = false
  }

  // A code is drawn again only when it is another code, not each time Echo speaks.
  readonly property string codeText: st && st.code ? st.code.text : ""
  property var codeRows: []
  onCodeTextChanged: codeRows = st && st.code ? st.code.rows : []
  // Why no code shows, when Echo makes none; and whether it stopped making them, unscanned for too long.
  readonly property string codeProblem: pairing && pairing.problem ? String(pairing.problem) : ""
  readonly property bool codeStopped: !!pairing && pairing.stopped === true

  // The code is on show: the person asked to pair an iPhone or iPad, or no device is allowed yet as the panel
  // opens, so the first thing a click on the icon gives is the code that lets one in.
  property bool adding: false
  readonly property bool lonely: st !== null && devices.length === 0
  onLonelyChanged: if (opened && lonely) adding = true
  // One more device is allowed: the one the code was for, so the code has done its work.
  readonly property int allowed: devices.length
  property int allowedBefore: 0
  onAllowedChanged: {
    if (allowed > allowedBefore) adding = false
    allowedBefore = allowed
  }
  readonly property string view: adding && st !== null ? "code" : "main"
  readonly property bool showsCode: opened && view === "code"
  onShowsCodeChanged: if (st) ask(showsCode ? "code show" : "code hide")

  // What Echo answered when it couldn't do what was asked, and when what was asked was to share this computer.
  property string problem: ""
  property string startProblem: ""
  // Asked to turn sharing on or off, and not there yet.
  property bool turning: false
  property bool wanted: false
  // What was asked and isn't answered yet, in the order Echo answers.
  property var asked: []

  // --- The computers this one opens ------------------------------------------------------------------------------

  // Each as `list --json` gives it, the paired ones, once each.
  property var macs: []
  property bool looking: false
  // A look has said what there is: until then nothing is known, which isn't the same as none.
  property bool looked: false
  readonly property var shownMacs: macs.slice(0, 5)
  readonly property int more: Math.max(0, macs.length - shownMacs.length)
  readonly property bool none: macs.length === 0 && looked

  function seek() {
    if (finder.running) return
    looking = true
    finder.running = true
  }

  function idOf(mac) { return mac ? String(mac.key || mac.address) : "" }

  function listed(line) {
    var said = null
    try { said = JSON.parse(line) } catch (e) { return }
    if (!Array.isArray(said)) return
    var list = []
    var at = ({})
    for (var i = 0; i < said.length; i++) {
      var mac = said[i]
      if (!mac.paired) continue
      var id = idOf(mac)
      // Until it answers this look, it stands as the last look left it.
      if (mac.sharing === null) {
        for (var j = 0; j < macs.length; j++) {
          if (idOf(macs[j]) !== id || macs[j].sharing === null) continue
          mac = Object.assign({}, mac, { sharing: macs[j].sharing, otherKey: macs[j].otherKey })
          break
        }
      }
      // Found at two addresses, it is one computer: the address that answers stands for it.
      if (id in at) {
        if (mac.sharing === true && list[at[id]].sharing !== true) list[at[id]] = mac
        continue
      }
      at[id] = list.length
      list.push(mac)
    }
    macs = list
    looked = true
  }

  // How a computer is drawn: Echo is told no model, so its name says.
  function glyphFor(name) {
    var words = String(name || "").toLowerCase()
    if (/phone/.test(words)) return "phone"
    if (/ipad|tablet/.test(words)) return "tablet"
    if (/imac|desktop/.test(words)) return "desktop"
    if (/mini|studio|mac pro/.test(words)) return "box"
    return "laptop"
  }
  function deviceGlyph(kind, name) {
    return kind === "iphone" ? "phone" : kind === "ipad" ? "tablet" : glyphFor(name)
  }

  // What a row says of a computer: the words, the dot before them, and whether the row is dimmed.
  function stateOf(mac) {
    if (!mac) return { text: "", dot: "", dimmed: false }
    if (mac.otherKey) return { text: "Not the computer you paired", dot: "waiting", dimmed: false }
    if (mac.sharing === true) return { text: "Sharing", dot: "live", dimmed: false }
    if (mac.sharing !== false && looking) return { text: "Looking…", dot: "", dimmed: false }
    return { text: "Not answering", dot: "", dimmed: true }
  }

  Process {
    id: finder
    command: [root.command, "list", "--json"]
    stdout: SplitParser { onRead: function(line) { root.listed(line) } }
    onRunningChanged: {
      if (running) return
      root.looking = false
      root.looked = true
    }
  }

  // --- The rows the keyboard moves over, top to bottom -----------------------------------------------------------

  readonly property var rows: {
    if (view === "code") return []
    var list = []
    for (var i = 0; i < shownMacs.length; i++) {
      if (!stateOf(shownMacs[i]).dimmed) list.push("mac:" + idOf(shownMacs[i]))
    }
    if (none) list.push("pairing")
    list.push("window")
    if (st) list.push("pair")
    list.push("settings", "quit")
    return list
  }
  // The row the pointer is over or the keys moved to, by name: it stays the same row when the list changes.
  property string current: ""
  readonly property int cursor: rows.indexOf(current)

  function move(dy) {
    if (dy === 0 || rows.length === 0) return
    var at = cursor
    current = rows[at < 0 ? (dy > 0 ? 0 : rows.length - 1) : (at + dy + rows.length) % rows.length]
  }
  function point(what, over) {
    if (over) current = what
    else if (current === what) current = ""
  }

  // A device's asking is shown by one widget of those the bar has, a card over the screen it is on: see Floor.
  readonly property string screenName: {
    var window = root.QsWindow.window
    return window && window.screen ? window.screen.name : ""
  }
  readonly property int requestId: request ? request.id : 0
  onRequestIdChanged: if (requestId > 0) Floor.claim(requestId)
  readonly property bool fronts: Floor.holder === root
  // The asking nobody answered in time, for the moment after it ran out.
  property var lapsed: null
  // What the card over the screen says, where this widget shows it.
  readonly property string cardSays: !fronts ? "" : request ? (request.blocked ? "blocked" : "asks") : lapsed ? "ran out" : ""
  readonly property bool armed: card.armed
  Component.onCompleted: Floor.enter(root)
  Component.onDestruction: Floor.leave(root)

  // A device that came in: said for a few seconds in the corner of the screen, by the same one widget. One that
  // was already in as this loaded isn't news.
  property var arrived: null
  readonly property bool announces: fronts && (arrived !== null || landed !== null || unheard !== null)
  readonly property double sessionSince: session ? session.since : 0
  onSessionSinceChanged: {
    if (sessionSince > 0) {
      // It is in: the adding of it has ended.
      adding = false
      if (Math.abs(Date.now() - sessionSince) < 3000) {
        Floor.arrive(sessionSince, request !== null)
        arrived = session
        arrivedGone.restart()
      }
    } else {
      arrived = null
      // What stood in the way of a code has gone: the code is asked for again.
      if (showsCode && codeProblem !== "") ask("code show")
    }
  }

  // Files a device sent that were just saved here: said the same way.
  property var landed: null

  // It asked to hear this computer and may not: said once the same way, with how to let it.
  property var unheard: null
  readonly property double soundAsked: session && session.askedSound ? session.askedSound : 0
  onSoundAskedChanged: {
    if (soundAsked === 0 || Math.abs(Date.now() - soundAsked) > 3000) return
    Floor.arrive(soundAsked, request !== null)
    unheard = { viewer: session.viewer, unheard: true }
    unheardGone.restart()
  }

  onOpenedChanged: {
    current = ""
    if (opened) {
      // Where this computer is reached is read again for a panel that opens, and its computers are looked for.
      if (st) ask("state")
      Look.reread()
      adding = lonely
      seek()
    } else {
      adding = false
      problem = ""
    }
  }

  function ask(line) {
    if (bridge.running) {
      if (line !== "state") asked.push(line)
      bridge.write(line + "\n")
      return true
    }
    problem = "Echo isn't answering. It is looked for at " + command
    problemGone.restart()
    return false
  }

  function heard(line) {
    var said = null
    try { said = JSON.parse(line) } catch (e) { return }
    if (!said) return
    if ("state" in said) {
      st = said.state
      if (turning && (st !== null) === wanted) turning = false
      // Echo is told that the asking is shown here, each time it starts: what else would show it then doesn't.
      if (st && st.card === false) ask("card")
      var late = st && st.lapsed ? st.lapsed : null
      if (!late || st.request) {
        lapsed = null
      } else if ((!lapsed || lapsed.at !== late.at) && Date.now() - late.at < 2000) {
        lapsed = late
        lapsedGone.restart()
      }
      var files = st && st.landed ? st.landed : null
      if (files && (!landed || landed.at !== files.at) && Math.abs(Date.now() - files.at) < 2000) {
        Floor.arrive(files.at, request !== null)
        landed = files
        landedGone.restart()
      }
    } else if (said.reply) {
      var what = asked.length > 0 ? asked.shift() : ""
      if (said.reply.ok !== false) return
      var why = String(said.reply.error || "Echo couldn't do that.")
      if (what === "on" || what === "off") turning = false
      if (what === "on") {
        startProblem = why
      } else if (what.indexOf("code ") !== 0) {
        // Why no code can be made is said where the code would be.
        problem = why
        problemGone.restart()
      }
    }
  }

  function share(on) {
    if (turning) return
    startProblem = ""
    if (!ask(on ? "on" : "off")) return
    wanted = on
    turning = true
    turned.restart()
  }

  // Echo's window, started or brought forward, with what it is to show.
  function launch(words) {
    Quickshell.execDetached([launcher].concat(words))
    close()
  }

  function act(what) {
    if (what === "on") share(true)
    else if (what === "off") share(false)
    else if (what === "allow") card.allow()
    else if (what === "deny") card.deny()
    else if (what === "stop" || what === "mute") ask(what)
    else if (what === "pair") adding = true
    else if (what === "done") adding = false
    else if (what === "again") ask("code show")
    else if (what === "window") launch([])
    else if (what === "settings") launch(["--settings"])
    else if (what === "pairing") launch(["--pair"])
    else if (what === "quit") {
      // Echo is its window and what shares this computer: quitting ends both. The icon stays, to start it again.
      if (st) share(false)
      launch(["--quit"])
    } else if (what.indexOf("mac:") === 0) {
      launch(["--open", what.slice(4)])
    }
  }

  function quoted(name) { return "“" + String(name || "A device") + "”" }

  function clock(ms) { return Qt.formatTime(new Date(ms), "hh:mm") }

  // Echo's mark says here what it says in a Mac's menu bar: a ring behind the disc while this computer isn't
  // shared, the ring filled in while it is, the mark on a capsule in the status colour while a device uses this
  // computer, and breathing, as a ring, while a device asks.
  readonly property bool inUse: session !== null
  readonly property bool asking: request !== null
  readonly property bool filled: inUse || (st !== null && !asking)
  readonly property string look: (inUse ? "in use" : st ? "shared" : "idle") + (asking ? ", asking" : "")

  // The status colour the person left on the theme's accent is the one the shell has.
  Binding {
    target: Look
    property: "givenAccent"
    value: Commons.Color.accent
  }

  readonly property string summary: !st ? "Not sharing"
    : request ? quoted(request.viewer) + " wants to connect"
    : session ? "In use by " + quoted(session.viewer) + (session.hears ? ", which hears this computer" : "")
    : "Sharing"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Process {
    id: bridge
    command: root.port === 7678
      ? [root.command, "host", "watch"]
      : [root.command, "host", "--port", String(root.port), "watch"]
    stdinEnabled: true
    stdout: SplitParser { onRead: function(line) { root.heard(line) } }
    onRunningChanged: {
      if (running) return
      root.st = null
      root.lapsed = null
      root.asked = []
      root.turning = false
      again.restart()
    }
  }

  // The bar hands a widget its settings a moment after making it, so the
  // bridge starts a moment in. It ends by itself only if Echo isn't installed
  // or was replaced as it ran, and is then tried again every so often.
  Timer {
    id: again
    interval: 100
    repeat: true
    running: true
    onTriggered: {
      interval = 10000
      if (!bridge.running) bridge.running = true
      // The computers are looked for once as this loads, so the panel has them the first time it opens.
      if (!root.looked) root.seek()
    }
  }

  // Other settings: the bridge is ended, and started with them once it has gone.
  readonly property string bridgeSettings: command + "\n" + port
  onBridgeSettingsChanged: {
    again.interval = 100
    if (bridge.running) bridge.running = false
    else again.restart()
  }
  Timer { id: lapsedGone; interval: 2000; onTriggered: root.lapsed = null }
  Timer { id: problemGone; interval: 8000; onTriggered: root.problem = "" }
  Timer { id: arrivedGone; interval: 5000; onTriggered: root.arrived = null }
  Timer { id: landedGone; interval: 5000; onTriggered: root.landed = null }
  Timer { id: unheardGone; interval: 8000; onTriggered: root.unheard = null }
  Timer { id: turned; interval: 12000; onTriggered: root.turning = false }

  ApprovalCard {
    id: card
    screen: root.QsWindow.window ? root.QsWindow.window.screen : null
    request: root.fronts ? root.request : null
    lapsed: root.fronts ? root.lapsed : null
    onAnswered: function(id, allow) { root.ask((allow ? "allow " : "deny ") + id) }
    onStopAsked: root.ask("stop")
  }

  Banner {
    screen: root.QsWindow.window ? root.QsWindow.window.screen : null
    session: root.fronts ? root.arrived : null
    landed: root.fronts ? root.landed : null
    unheard: root.fronts ? root.unheard : null
    stops: root.session !== null
    readonly property real thickness: !root.bar || root.bar.barHidden ? 0
      : typeof root.bar.barSizeFor === "function" && root.screenName !== "" ? root.bar.barSizeFor(root.screenName)
      : root.bar.barSize
    barTop: root.bar && root.bar.position === "top" ? thickness : 0
    barRight: root.bar && root.bar.position === "right" ? thickness : 0
    onStopAsked: root.ask("stop")
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // The button has no glyph of its own: the mark is drawn over it, a glyph's height and wider than one. The
    // slot widens by what the mark adds, so the margins either side stay an icon's.
    hasVisualContent: true
    fixedWidth: button.vertical ? -1 : button.slotSize + Math.round(badge.width - Style.bar.iconSize)
    dimmed: !root.st
    tooltipText: "Echo: " + root.summary
    onPressed: function(b) { root.toggle() }

    Item {
      id: badge
      // As on a Mac, where the mark is 13 high, and 12 on a capsule 18 high with 6 either side of it. A bar down
      // the side of the screen has less room across.
      readonly property real grown: Style.bar.iconSize / 13
      readonly property real padding: button.vertical ? 3 * grown : 6 * grown
      anchors.centerIn: parent
      width: mark.width + (root.inUse ? padding * 2 : 0)
      height: root.inUse ? Math.round(18 * grown) : mark.height
      scale: button.pressScale
      // Held still where motion is reduced.
      opacity: root.asking && Style.reduceMotion ? 0.6 : 1

      Rectangle {
        visible: root.inUse
        anchors.fill: parent
        radius: height / 2
        color: Look.status
      }

      EchoMark {
        id: mark
        anchors.centerIn: parent
        markHeight: root.inUse ? Math.round(12 * badge.grown) : Style.bar.iconSize
        filled: root.filled
        color: root.inUse ? Look.statusInk : root.asking ? button.activeColor : button.foreground
      }

      SequentialAnimation {
        running: root.asking && !Style.reduceMotion
        loops: Animation.Infinite
        NumberAnimation { target: badge; property: "opacity"; to: 0.35; duration: 1200; easing.type: Easing.InOutSine }
        NumberAnimation { target: badge; property: "opacity"; to: 1; duration: 1200; easing.type: Easing.InOutSine }
        // Back to the binding above, which the animation's writes replaced.
        onStopped: badge.opacity = Qt.binding(function() { return root.asking && Style.reduceMotion ? 0.6 : 1 })
      }
    }
  }

  // --- The panel's parts ------------------------------------------------------------------------------------------

  // A line across the panel, with 6 above and below.
  component Divider: Item {
    width: parent ? parent.width : 0
    height: 13
    Rectangle {
      y: 6
      width: parent.width
      height: 1
      color: Look.divider
    }
  }

  // A row of the menu under the computers.
  component MenuRow: Item {
    id: menuRow
    required property string what
    property string title: ""

    width: parent ? parent.width : 0
    height: 28

    Rectangle {
      anchors.fill: parent
      radius: 10
      color: Look.fill
      visible: root.current === menuRow.what
    }
    Words {
      x: 10
      width: parent.width - 20
      anchors.verticalCenter: parent.verticalCenter
      text: menuRow.title
    }
    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      onContainsMouseChanged: root.point(menuRow.what, containsMouse)
      onClicked: root.act(menuRow.what)
    }
  }

  // Something that comes into an open panel: from a little above, as it fades in.
  component Arriving: Item {
    id: arriving
    property bool here: false
    property real tall: 0
    default property alias inside: holder.data

    visible: here
    width: parent ? parent.width : 0
    height: tall
    onHereChanged: if (here && root.opened && panel.heightLive) entrance.restart()

    Item {
      id: holder
      anchors.fill: parent
      transform: Translate { id: shift }
    }
    ParallelAnimation {
      id: entrance
      NumberAnimation { target: holder; property: "opacity"; from: 0; to: 1; duration: Look.panelChange }
      NumberAnimation { target: shift; property: "y"; from: -4; to: 0; duration: Look.panelChange; easing.type: Easing.OutCubic }
    }
  }

  // The card is Echo's own, 300 across, and 340 with the code. Omarchy's panel places it under the icon, grows it
  // out of the bar and gives it the keyboard.
  readonly property real across: view === "code" ? 340 : 300
  property real drawnAcross: across
  Behavior on drawnAcross {
    enabled: panel.heightLive
    NumberAnimation { duration: Look.panelChange; easing.type: Easing.OutCubic }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keys
    padding: 0
    borderSpec: Commons.Border.none()
    contentWidth: panel.fittedContentWidth(root.drawnAcross)
    contentHeight: panel.fittedContentHeight(root.view === "code" ? code.height + 48 : main.height + 12)

    PanelKeyCatcher {
      id: keys
      anchors.fill: parent
      onMoveRequested: function(dx, dy) { root.move(dy) }
      onActivateRequested: {
        if (root.view === "code") code.act()
        else if (root.cursor >= 0) root.act(root.rows[root.cursor])
      }
      onCloseRequested: {
        if (root.view === "code") root.adding = false
        else root.close()
      }
      onTabRequested: function(direction) { root.switchPanel(direction) }

      // Omarchy's card under this is made clear and Echo's is drawn in its place: its colour, its corners and
      // its shadow, which reaches past the card and so is drawn beside it, not in it. The card is found among
      // the parents; were it not there, Echo's would be drawn here, on Omarchy's own.
      property Item surface: null
      Component.onCompleted: {
        var item = keys.parent
        while (item && item.borderSpec === undefined) item = item.parent
        if (!item || !item.parent) return
        item.color = "transparent"
        ground.parent = item.parent
        surface = item
      }

      Item {
        id: ground
        z: -1
        x: keys.surface ? keys.surface.x : 0
        y: keys.surface ? keys.surface.y : 0
        width: keys.surface ? keys.surface.width : keys.width
        height: keys.surface ? keys.surface.height : keys.height
        opacity: keys.surface ? keys.surface.opacity : 1
        transform: Scale {
          origin.x: panel.growOrigin.x
          origin.y: panel.growOrigin.y
          xScale: keys.surface ? 0.97 + 0.03 * keys.surface.opacity : 1
          yScale: xScale
        }

        RectangularShadow {
          anchors.fill: parent
          radius: plate.radius
          blur: 28
          spread: 0
          offset: Qt.vector2d(0, 8)
          color: Look.shadow
        }
        Rectangle {
          id: plate
          anchors.fill: parent
          radius: root.view === "code" ? 22 : 16
          color: Look.floating
          border.width: 1
          border.color: Look.floatingStroke
          border.pixelAligned: false
          Behavior on radius {
            enabled: panel.heightLive
            NumberAnimation { duration: Look.panelChange }
          }
        }
      }

      // ---------- The panel ----------
      Item {
        x: 6
        y: 6
        width: 288
        height: main.height
        visible: opacity > 0
        opacity: root.view === "main" ? 1 : 0
        Behavior on opacity {
          enabled: panel.heightLive
          NumberAnimation { duration: Look.crossFade }
        }

        Column {
          id: main
          width: parent.width

          Item {
            width: parent.width
            height: 8 + titles.height + 8

            Column {
              id: titles
              x: 10
              y: 8
              width: parent.width - 20 - 44 - 10
              spacing: 1

              Words {
                width: parent.width
                text: "Share this computer"
                weight: Look.semibold
              }
              Words {
                width: parent.width
                text: root.st ? "On. Approved devices can open it." : "Off. No other device can see it."
                size: 11
                color: Look.secondary
              }
            }
            EchoSwitch {
              anchors.right: parent.right
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              checked: root.st !== null
              busy: root.turning
              onAsked: function(on) { root.share(on) }
            }
          }

          // Sharing was asked for and didn't start.
          Arriving {
            here: root.startProblem !== ""
            tall: 2 + callout.height + 6

            Rectangle {
              id: callout
              y: 2
              width: parent.width
              height: 10 + telling.height + 10
              radius: 10
              color: Look.waitingSoft

              Item {
                x: 10
                y: 10
                width: 16
                height: 16
                Icon {
                  id: sign
                  anchors.centerIn: parent
                  name: "warning"
                  size: 15
                  color: Look.waiting
                }
                // The mark in the sign: the ground seen through it.
                Rectangle {
                  x: 7.25
                  y: 5.2
                  width: 1.5
                  height: 4.4
                  radius: 0.75
                  color: Look.ink
                }
                Rectangle {
                  x: 7.1
                  y: 10.7
                  width: 1.8
                  height: 1.8
                  radius: 0.9
                  color: Look.ink
                }
              }
              Column {
                id: telling
                x: 36
                y: 10
                width: parent.width - 36 - 10

                Words {
                  width: parent.width
                  text: "Sharing couldn't start"
                  size: 12
                  weight: Look.semibold
                }
                Item { width: 1; height: 2 }
                Words {
                  width: parent.width
                  text: root.startProblem
                  size: 11
                  color: Look.secondary
                  wrapMode: Text.Wrap
                  elide: Text.ElideRight
                  maximumLineCount: 4
                  lineHeightMode: Text.FixedHeight
                  lineHeight: 15.5
                }
                Item { width: 1; height: 10 }
                CapsuleButton {
                  text: "Try Again"
                  onClicked: root.share(true)
                }
              }
            }
          }

          // Something else Echo couldn't do.
          Item {
            visible: root.problem !== "" && root.startProblem === ""
            width: parent.width
            height: trouble.height + 6

            Words {
              id: trouble
              x: 10
              width: parent.width - 20
              text: root.problem
              size: 11
              color: Look.waiting
              wrapMode: Text.Wrap
              maximumLineCount: 3
              lineHeightMode: Text.FixedHeight
              lineHeight: 15.5
            }
          }

          // The device using this computer, and the way to stop it.
          Arriving {
            here: root.session !== null
            tall: person.height

            Rectangle {
              id: person
              width: parent.width
              height: 10 + who.height + (hearing.visible ? hearing.height : 0) + 10
              radius: 10
              color: Look.statusSoft

              MacLabel {
                id: who
                x: 10
                y: 10
                width: parent.width - 20 - stop.width - 10
                lit: true
                glyph: root.session ? root.deviceGlyph(root.session.kind, root.session.viewer) : "laptop"
                name: root.session ? String(root.session.viewer) : ""
                line: root.session ? "Controlling · since " + root.clock(root.session.since) : ""
                lineColor: Look.label
              }
              CapsuleButton {
                id: stop
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: who.verticalCenter
                text: "Stop"
                onClicked: root.act("stop")
              }

              // While it hears this computer, that is said under it, with the way to stop it.
              Item {
                id: hearing
                visible: root.session !== null && root.session.hears === true
                x: 10
                y: who.y + who.height
                width: parent.width - 20
                height: 10 + silence.height

                Icon {
                  x: (Look.tile - width) / 2
                  anchors.verticalCenter: silence.verticalCenter
                  name: "sound"
                  size: 13
                  color: Look.secondary
                }
                Words {
                  anchors.left: parent.left
                  anchors.leftMargin: Look.tile + 10
                  anchors.right: silence.left
                  anchors.rightMargin: 8
                  anchors.verticalCenter: silence.verticalCenter
                  text: "Hears this computer"
                  size: 11
                  color: Look.secondary
                }
                CapsuleButton {
                  id: silence
                  y: 10
                  anchors.right: parent.right
                  text: "Stop Sound"
                  onClicked: root.act("mute")
                }
              }
            }
          }

          Divider {}

          Item {
            width: parent.width
            height: 6 + heading.height + 4

            Words {
              id: heading
              x: 10
              y: 6
              text: "Your Computers"
              size: 11
              weight: Look.semibold
              color: Look.secondary
            }
          }

          // Not known yet.
          Item {
            visible: root.macs.length === 0 && !root.looked
            width: parent.width
            height: Look.rowHeight

            Spinner {
              x: 10 + (Look.tile - width) / 2
              anchors.verticalCenter: parent.verticalCenter
              size: 16
            }
            Words {
              x: 10 + Look.tile + 10
              width: parent.width - x - 10
              anchors.verticalCenter: parent.verticalCenter
              text: "Looking for your computers…"
              color: Look.secondary
            }
          }

          // None.
          Item {
            visible: root.none
            width: parent.width
            height: 14 + nothing.height + 12

            Column {
              id: nothing
              x: 16
              y: 14
              width: parent.width - 32

              Tile {
                anchors.horizontalCenter: parent.horizontalCenter
                glyph: "computers"
              }
              Item { width: 1; height: 8 }
              Words {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: "No other computers yet"
                weight: Look.semibold
              }
              Item { width: 1; height: 3 }
              Words {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: "On your other computer, open Echo and turn on sharing."
                size: 11
                color: Look.secondary
                wrapMode: Text.Wrap
                elide: Text.ElideNone
                lineHeightMode: Text.FixedHeight
                lineHeight: 15.5
              }
              Item { width: 1; height: 12 }
              CapsuleButton {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Pair…"
                onClicked: root.act("pairing")
              }
            }
          }

          Repeater {
            model: root.shownMacs

            Item {
              id: macRow
              required property var modelData
              readonly property var says: root.stateOf(modelData)
              readonly property string what: "mac:" + root.idOf(modelData)
              readonly property bool lit: !says.dimmed && root.current === what

              width: main.width
              height: Look.rowHeight

              Rectangle {
                anchors.fill: parent
                radius: 10
                color: Look.fill
                visible: macRow.lit
              }
              MacLabel {
                x: 10
                width: parent.width - 20 - (opens.visible ? opens.width + 8 : 0)
                anchors.verticalCenter: parent.verticalCenter
                glyph: root.glyphFor(macRow.modelData.name)
                name: String(macRow.modelData.name)
                line: macRow.says.text
                dot: macRow.says.dot
                dimmed: macRow.says.dimmed
              }
              Words {
                id: opens
                visible: macRow.lit
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: "Open"
                size: 12
                weight: Look.medium
                color: Look.accent
              }
              MouseArea {
                anchors.fill: parent
                enabled: !macRow.says.dimmed
                hoverEnabled: true
                onContainsMouseChanged: root.point(macRow.what, containsMouse)
                onClicked: root.act(macRow.what)
              }
            }
          }

          Item {
            visible: root.more > 0
            width: parent.width
            height: 4 + others.height + 8

            Words {
              id: others
              x: 10
              y: 4
              text: root.more + " more " + (root.more === 1 ? "is" : "are") + " in Echo"
              size: 12
              color: Look.secondary
            }
          }

          Divider {}

          MenuRow { what: "window"; title: "Open Echo" }
          MenuRow { visible: root.st !== null; what: "pair"; title: "Pair iPhone or iPad…" }
          MenuRow { what: "settings"; title: "Settings…" }
          MenuRow { what: "quit"; title: "Quit Echo" }
        }
      }

      // ---------- The code an iPhone or iPad scans ----------
      Item {
        x: 24
        y: 24
        width: 292
        height: code.height
        visible: opacity > 0
        opacity: root.view === "code" ? 1 : 0
        Behavior on opacity {
          enabled: panel.heightLive
          NumberAnimation { duration: Look.crossFade }
        }

        PairCode {
          id: code
          width: parent.width
          asking: root.request !== null
          problem: root.codeProblem
          stopped: root.codeStopped
          // Only in a panel that is open: the bar has one on each monitor, and each hears of the code.
          rows: root.opened ? root.codeRows : []
          blocker: root.session ? String(root.session.viewer) : ""
          address: root.addresses.length > 0 ? String(root.addresses[0]) : ""
          onAgainAsked: root.act("again")
          onStopAsked: root.act("stop")
          onCloseAsked: root.act("done")
        }
      }
    }
  }
}
