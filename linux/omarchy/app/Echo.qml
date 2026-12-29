pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What Echo's window shows, and what it asks for. Everything is done by `echo-linux`: this keeps three of its
// commands running and reads what they say.
//
//   host watch            what this computer shares, and who uses it or asks to
//   list --json           the computers this one opens, and those found nearby; it ends, and is run again
//   connect … --events    opening one of them, a line for each step
Singleton {
  id: echo

  readonly property string bin: Quickshell.env("ECHO_BIN") || (Quickshell.env("HOME") + "/.local/bin/echo-linux")
  readonly property string port: Quickshell.env("ECHO_HOST_PORT") || "7678"
  // Whether a window is on show: nothing is looked for behind a hidden one.
  property bool watching: true

  // --- What the window shows ------------------------------------------------------------------------------------

  // The chosen computer, by `idOf`, or none: the page that pairs.
  property string chosen: ""
  // Whether one was chosen yet: the first paired computer is, when the list first comes.
  property bool chose: false
  // The sheet with the code a phone scans, and the window it stands over: "window" or "settings".
  property bool sheet: false
  property string sheetAt: "window"
  // The settings: a window of their own.
  property bool settings: false
  // Echo's own window. Opened for its settings alone, Echo has only those until its window is asked for.
  property bool windowed: Quickshell.env("ECHO_START") !== "settings"
  // Echo's number, as the installer wrote it beside these files.
  property string version: ""

  function choose(id) {
    if (visit !== null && visit.id !== id) {
      if (pending) cancel()
      else dismiss()
    }
    chose = true
    chosen = id
  }

  // --- This computer ---------------------------------------------------------------------------------------------

  // What it shares, as `host watch` says it, or null while it isn't shared.
  property var host: null
  // Asked to turn sharing on or off, and not there yet.
  property bool turning: false
  property bool wanted: false
  property string problem: ""
  // Why sharing didn't start, kept until it does or is asked for again.
  property string stuck: ""
  property string hostname: ""
  property string lastName: ""
  property bool laptop: false

  readonly property bool shared: host !== null
  readonly property string here: host ? host.name : lastName !== "" ? lastName : hostname !== "" ? hostname : "This computer"
  readonly property string hereGlyph: laptop ? "laptop" : "desktop"
  readonly property var session: host && host.session ? host.session : null
  readonly property var request: host && host.request ? host.request : null
  // Something else on this computer puts a device's asking over the whole screen, as the bar does.
  readonly property bool carded: host !== null && host.card === true
  // The asking nobody answered in time, for the moment after it ran out.
  property var lapsed: null
  readonly property var pairing: host && host.pairing ? host.pairing : null
  readonly property var devices: host && host.devices ? host.devices : []
  // The code a phone scans. Its rows are taken again only when the code changes, not with every line heard.
  readonly property string codeText: host && host.code ? host.code.text : ""
  property var codeRows: []
  onCodeTextChanged: codeRows = host && host.code ? host.code.rows : []
  // A code was asked for while this computer wasn't shared: it is asked for again once it is.
  property bool codeWanted: false

  function tell(line) {
    if (bridge.running) {
      bridge.write(line + "\n")
      return true
    }
    complain("Echo isn't answering. It is looked for at " + bin)
    return false
  }

  function complain(text) {
    problem = text
    problemGone.restart()
  }

  function share(on) {
    if (turning) return
    if (!tell(on ? "on" : "off")) return
    stuck = ""
    wanted = on
    turning = true
    turned.restart()
  }

  function showCode() {
    if (shared) {
      tell("code show")
    } else {
      codeWanted = true
      share(true)
    }
  }
  function hideCode() {
    codeWanted = false
    if (shared) tell("code hide")
  }
  // The sheet with the code, over the window named: "window" or "settings".
  function codeOver(where) {
    if (where !== "settings") windowed = true
    sheetAt = where
    sheet = true
    showCode()
  }
  function closeSheet() {
    sheet = false
    hideCode()
  }
  function allow(id) { tell("allow " + id) }
  function deny(id) { tell("deny " + id) }
  function stopSession() { tell("stop") }
  // A device let in before has to ask again.
  function forgetDevice(key) { tell("forget " + key) }
  // The device using this computer hears it no more, until it asks again.
  function stopSound() { tell("mute") }
  // Whether a device may hear all that this computer plays, and type its password at its lock screen.
  function letHear(key, may) { tell("hear " + key + (may ? " on" : " off")) }
  function letUnlock(key, may) { tell("unlock " + key + (may ? " on" : " off")) }

  function heard(line) {
    var said = null
    try { said = JSON.parse(line) } catch (e) { return }
    if (!said) return
    if ("state" in said) {
      host = said.state
      if (host) {
        lastName = host.name
        stuck = ""
      }
      const late = host && host.lapsed ? host.lapsed : null
      if (!late || host.request) {
        lapsed = null
      } else if ((!lapsed || lapsed.at !== late.at) && Date.now() - late.at < 2000) {
        lapsed = late
        lapsedGone.restart()
      }
      if (turning && shared === wanted) turning = false
      if (shared && codeWanted) {
        codeWanted = false
        tell("code show")
      }
    } else if (said.reply && said.reply.ok === false) {
      const why = String(said.reply.error || "Echo couldn't do that.")
      if (turning && wanted && !shared) stuck = "Sharing couldn't start: " + why + (why.endsWith(".") ? "" : ".")
      else complain(why)
      turning = false
      codeWanted = false
    }
  }

  Timer { id: lapsedGone; interval: 2000; onTriggered: echo.lapsed = null }

  Process {
    id: bridge
    command: [echo.bin, "host", "--port", echo.port, "watch"]
    stdinEnabled: true
    stdout: SplitParser { onRead: function(line) { echo.heard(line) } }
    onRunningChanged: if (!running) { echo.host = null; again.restart() }
  }
  // It ends by itself only if Echo isn't installed or was replaced as it ran, and is then tried again every so often.
  Timer {
    id: again
    interval: 50
    repeat: true
    running: true
    onTriggered: {
      interval = 10000
      if (!bridge.running) bridge.running = true
    }
  }
  Timer {
    id: turned
    interval: 12000
    onTriggered: {
      // It was started and didn't stay: most often the port is taken.
      if (echo.turning && echo.wanted && !echo.shared) echo.stuck = "Sharing couldn't start. Another copy of Echo may be open."
      echo.turning = false
      echo.codeWanted = false
    }
  }
  Timer { id: problemGone; interval: 8000; onTriggered: echo.problem = "" }

  FileView {
    path: "/etc/hostname"
    onLoaded: echo.hostname = text().trim()
  }
  FileView {
    path: Quickshell.shellDir + "/version"
    printErrors: false
    onLoaded: echo.version = text().trim()
  }
  // A computer with a battery is drawn as a laptop.
  Process {
    running: true
    command: ["sh", "-c", "ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1"]
    stdout: SplitParser { onRead: function(line) { if (line.trim() !== "") echo.laptop = true } }
  }

  // --- The computers this one opens ------------------------------------------------------------------------------

  // Each as `list --json` gives it: name, address, dial, route, key, paired, sharing, otherKey, opened.
  property var macs: []
  // The list as the last look left it, and what the look under way has said so far.
  property var before: []
  property var said: null
  property bool looking: false
  // Asked to look while a look was under way: another follows it.
  property bool lookAfter: false
  readonly property var paired: macs.filter(function(mac) { return mac.paired })
  readonly property var nearby: macs.filter(function(mac) { return !mac.paired && mac.sharing === true })

  function look() {
    if (finder.running) {
      lookAfter = true
      return
    }
    looking = true
    before = macs
    said = null
    finder.running = true
  }

  function idOf(mac) { return mac ? String(mac.key || mac.address) : "" }

  function find(id) {
    for (var i = 0; i < macs.length; i++) if (idOf(macs[i]) === id) return macs[i]
    return null
  }

  // A computer asked for from outside the window, as the bar's panel does, by `idOf`. The list may not have it yet,
  // or not know yet whether it shares: it is opened once a look says it does, and only chosen if it doesn't.
  property string wantedOpen: ""
  function openById(id) {
    if (visit !== null && visit.id === id && (pending || phase === "open")) return
    windowed = true
    wantedOpen = id
    var mac = find(id)
    if (mac) choose(id)
    if (mac && mac.sharing === true) meet(false)
    else if (!finder.running) look()
  }
  function meet(over) {
    if (wantedOpen === "") return
    var mac = find(wantedOpen)
    if (mac && mac.sharing === true && !mac.otherKey) {
      wantedOpen = ""
      open(mac)
    } else if (over) {
      if (mac) choose(wantedOpen)
      wantedOpen = ""
    }
  }

  // How a computer is drawn: Echo is told no model, so its name says.
  function glyphFor(name) {
    var words = String(name || "").toLowerCase()
    if (/imac|desktop/.test(words)) return "desktop"
    if (/mini|studio|mac pro/.test(words)) return "box"
    return "laptop"
  }

  function busyWith(mac) { return visit !== null && visit.id === idOf(mac) && pending }

  // What a row says of a computer: the words, the dot before them, and whether the row is dimmed.
  function stateOf(mac) {
    if (!mac) return { text: "", dot: "", dimmed: false }
    if (busyWith(mac)) return { text: "Connecting…", dot: "", dimmed: false }
    if (mac.otherKey) return { text: "Not the computer you paired", dot: "waiting", dimmed: false }
    if (mac.sharing === true) return { text: "Sharing", dot: "live", dimmed: false }
    if (mac.sharing !== false && looking) return { text: "Looking…", dot: "", dimmed: false }
    return { text: "Not answering", dot: "", dimmed: true }
  }

  // The same in a page's words.
  function pageStateOf(mac) {
    if (!mac) return ""
    if (busyWith(mac)) return "Connecting…"
    if (mac.otherKey) return "Not the computer you paired"
    if (mac.sharing === true) return mac.route === "network" ? "On this network" : "Reached over Tailscale"
    if (mac.sharing !== false && looking) return "Looking…"
    return "Not answering. Wake it, and check that Echo is sharing there."
  }

  // Whether it is worth asking for: it answered, or hasn't been asked yet.
  function canOpen(mac) { return !!mac && !mac.otherKey && (mac.sharing === true || (mac.sharing !== false && looking)) }

  // How a device is drawn. One let in before Echo kept what it is says so only by its name.
  function kindGlyph(kind, name) {
    if (kind === "iphone") return "phone"
    if (kind === "ipad") return "tablet"
    if (kind) return glyphFor(name)
    var words = String(name || "").toLowerCase()
    return /iphone|phone/.test(words) ? "phone" : /ipad|tablet/.test(words) ? "tablet" : glyphFor(name)
  }
  function kindWord(kind) { return kind === "iphone" ? "iPhone" : kind === "ipad" ? "iPad" : "other computer" }

  // When a computer was last opened from here, from seconds since 1970.
  function openedWords(seconds) {
    if (!seconds) return "Not yet"
    var then = new Date(seconds * 1000)
    var today = new Date()
    var midnight = new Date(today.getFullYear(), today.getMonth(), today.getDate())
    if (then >= midnight) return "Today at " + Qt.formatTime(then, "hh:mm")
    if (then >= new Date(midnight.getTime() - 86400000)) return "Yesterday"
    return Qt.formatDate(then, then.getFullYear() === today.getFullYear() ? "d MMM" : "d MMM yyyy")
  }

  function listed(line) {
    var rows = null
    try { rows = JSON.parse(line) } catch (e) { return }
    if (!Array.isArray(rows)) return
    said = rows
    // Until a computer answers this look, it stands as the last one left it: none goes dark, or off the list, for
    // the moment the asking takes.
    var seen = ({})
    var list = rows.map(function(row) {
      seen[idOf(row)] = true
      if (row.sharing !== null) return row
      for (var i = 0; i < before.length; i++) {
        var was = before[i]
        if (idOf(was) !== idOf(row) || was.sharing === null) continue
        return Object.assign({}, row, { sharing: was.sharing, dial: was.dial, route: was.route, otherKey: was.otherKey })
      }
      return row
    })
    for (var i = 0; i < before.length; i++) {
      if (!before[i].paired && !seen[idOf(before[i])]) list.push(before[i])
    }
    macs = list
    if (!chose && paired.length > 0) {
      chose = true
      chosen = idOf(paired[0])
    }
    meet(false)
  }

  Process {
    id: finder
    command: [echo.bin, "list", "--json"]
    stdout: SplitParser { onRead: function(line) { echo.listed(line) } }
    onRunningChanged: {
      if (running) return
      echo.looking = false
      echo.chose = true
      // The look is over: what it said last is the list.
      if (echo.said !== null) echo.macs = echo.said
      echo.before = []
      echo.meet(true)
      // The chosen one is gone: forgotten, or no longer nearby.
      if (echo.chosen !== "" && echo.find(echo.chosen) === null && echo.phase === "idle") echo.chosen = ""
      if (echo.lookAfter) {
        echo.lookAfter = false
        echo.look()
      }
    }
  }
  Timer {
    interval: 20000
    repeat: true
    running: echo.watching && echo.phase !== "open"
    triggeredOnStart: true
    onTriggered: echo.look()
  }

  // Forgetting and renaming: one at a time, and the list is read again after each.
  property var jobs: []
  function run(words) {
    jobs.push(words)
    pump()
  }
  function pump() {
    if (job.running || jobs.length === 0) return
    job.command = [bin].concat(jobs.shift())
    job.running = true
  }
  function forget(mac) { if (mac && mac.key) run(["forget", mac.key]) }
  function rename(mac, name) {
    var named = String(name || "").trim()
    if (mac && mac.key && named !== "" && named !== mac.name) run(["rename", mac.key, named])
  }
  Process {
    id: job
    stderr: SplitParser { onRead: function(line) { if (line.trim() !== "") echo.complain(line.trim()) } }
    onRunningChanged: {
      if (running) return
      echo.look()
      echo.pump()
      if (echo.jobs.length === 0 && !running && echo.afterJobs) {
        var then = echo.afterJobs
        echo.afterJobs = null
        then()
      }
    }
  }
  // What follows the last of them.
  property var afterJobs: null

  // --- Opening one -----------------------------------------------------------------------------------------------

  // idle, connecting, code (its code is compared), waiting (someone there has to allow), open (its window is up),
  // ended (it ended the session), failed.
  property string phase: "idle"
  // The computer being opened: id, key, name, address, dial, glyph, paired.
  property var visit: null
  property string code: ""
  // Why it failed: kind (unreachable, another-key, declined, ran-out, pair-again, failed) and what was said. Or why
  // it ended, where that is known: kind other-account or lost.
  property var failure: null
  // Connecting for longer than it usually takes.
  property bool slow: false
  // The person here said the codes differ.
  property bool differed: false
  // Asked to open one while the last was still going: it is opened once that has gone.
  property var next: null
  readonly property bool pending: phase === "connecting" || phase === "code" || phase === "waiting"

  function open(mac) {
    if (!mac) return
    if (caller.running) {
      next = mac
      if (pending) caller.write("stop\n")
      return
    }
    chose = true
    chosen = idOf(mac)
    differed = false
    visit = {
      id: idOf(mac), key: mac.key, name: mac.name, address: mac.address, dial: mac.dial, glyph: glyphFor(mac.name),
      paired: mac.paired === true
    }
    code = ""
    failure = null
    slow = false
    phase = "connecting"
    var words = [bin, "connect", mac.address, "--events"]
    if (mac.dial) words = words.concat(["--dial", mac.dial])
    // Called there what this computer is called when it is the one shared.
    if (host) words = words.concat(["--name", host.name])
    caller.command = words
    caller.running = true
    slowly.restart()
  }

  function openAgain() {
    var mac = visit ? find(visit.id) : null
    if (mac) open(mac)
    else if (visit) open(visit)
  }

  // It answered with another key than the one paired. Pairing again forgets that one and asks as a new computer.
  function check(mac) {
    if (!mac || pending) return
    chosen = idOf(mac)
    visit = {
      id: idOf(mac), key: mac.key, name: mac.name, address: mac.address, dial: mac.dial, glyph: glyphFor(mac.name),
      paired: true
    }
    failure = { kind: "another-key", text: "" }
    phase = "failed"
  }
  function pairAgain() {
    if (!visit || !visit.key) return
    var again = { key: null, name: visit.name, address: visit.address, dial: visit.dial, paired: false }
    afterJobs = function() { echo.open(again) }
    phase = "idle"
    run(["forget", visit.key])
  }

  // The code here and the code there are the same, or they aren't. Only the person at this computer says so.
  function answer(match) {
    if (!caller.running || phase !== "code") return
    differed = !match
    caller.write(match ? "match\n" : "differ\n")
  }
  function cancel() {
    if (caller.running) caller.write("stop\n")
    else phase = "idle"
  }
  function dismiss() { if (phase === "ended" || phase === "failed") phase = "idle" }

  function stepped(line) {
    var step = null
    try { step = JSON.parse(line) } catch (e) { return }
    if (!step || !step.event) return
    // Under the name it gives until it has one here.
    if (step.name && visit && !visit.paired) visit = Object.assign({}, visit, { name: step.name })
    if (step.event === "connecting") {
      phase = "connecting"
    } else if (step.event === "code") {
      code = String(step.code || "")
      phase = "code"
    } else if (step.event === "waiting") {
      phase = "waiting"
    } else if (step.event === "open") {
      phase = "open"
    } else if (step.event === "ask") {
      asked(step)
    } else if (step.event === "ended") {
      failure = step.why ? { kind: String(step.why), text: "" } : null
      phase = step.by === "there" ? "ended" : "idle"
    } else if (step.event === "failed") {
      failure = { kind: String(step.kind || "failed"), text: String(step.text || "") }
      phase = "failed"
    } else if (step.event === "stopped") {
      if (differed) {
        failure = { kind: "codes-differ", text: "" }
        phase = "failed"
      } else {
        phase = "idle"
      }
    }
  }

  // What the person asked for in the window of the computer that is open, which that window can't do itself:
  // another computer, opened once this one has gone; a computer to pair; the settings.
  function asked(step) {
    if (step.what === "open") {
      var id = String(step.id || "")
      var mac = find(id)
      // What becomes of it shows in Echo's window, as when it is asked for from the bar.
      windowed = true
      settings = false
      if (mac) choose(id)
      // One known to share is opened as this one goes; any other is looked for first.
      if (mac && mac.sharing === true && !mac.otherKey) next = mac
      else if (id !== "") wantedOpen = id
    } else if (step.what === "pair") {
      windowed = true
      settings = false
      choose("")
    } else if (step.what === "settings") {
      settings = true
    }
  }

  Process {
    id: caller
    stdinEnabled: true
    stdout: SplitParser { onRead: function(line) { echo.stepped(line) } }
    onRunningChanged: {
      if (running) return
      // Gone without a word.
      if (echo.pending || echo.phase === "open") echo.phase = "idle"
      if (echo.next) {
        var mac = echo.next
        echo.next = null
        echo.open(mac)
      } else {
        echo.look()
      }
    }
  }
  Timer { id: slowly; interval: 5000; onTriggered: if (echo.phase === "connecting") echo.slow = true }
}
