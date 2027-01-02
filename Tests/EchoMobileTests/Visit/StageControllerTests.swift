import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront
@testable import EchoMobile

@MainActor
struct StageControllerTests {
  private let choices = PreferenceStore.inMemory()

  private let viewerKey = KeyHash.sample("iPad")
  private let hostKey = KeyHash.sample("Studio")
  private let studio = PairedMac(
    name: "Studio",
    address: "Studio.local",
    key: KeyHash.sample("Studio"),
    mayConnectHere: false
  )
  private let clock = ManualClock()
  private let picture = CGSize(width: 100, height: 100)

  @Test("the button on the page of a Mac whose Echo is newer opens the app Echo is updated in")
  func downloadOpensUpdates() async throws {
    let opened = Recorder<Int>()
    let (stage, _) = try await makeStage(openUpdates: { opened.record(1) })
    stage.visit.send(.download)
    #expect(opened.all.count == 1)
  }

  @Test("the picture's shape is the display's, kept while reconnecting and gone when the visit ends")
  func shapeFollowsDisplay() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let (held, letGo) = AsyncStream<Void>.makeStream()
    let dials = Recorder<Int>()
    // The first dial reaches Studio. The second, as the visit reconnects, waits until the test lets it go, then finds
    // another Mac's key there, which ends the visit.
    let (stage, _) = try await makeStage(
      paired: [studio],
      dial: { _, _, _, _, _ throws(LinkError) in
        dials.record(1)
        guard dials.all.count > 1 else {
          return viewer
        }
        for await _ in held {}
        throw .otherKey("Studio")
      }
    )
    let (visit, pane) = (stage.visit, stage.pane)
    visit.connect(to: "Studio.local", called: "Studio", expecting: hostKey)
    #expect(pane.shape == nil)
    try await host.welcome()
    let display = DisplayInfo.retina16
    try await host.control.send(.displays(Displays(firstOf: [display])))
    let shape = CGSize(width: 3456, height: 2234)
    await eventually { pane.shape == shape }
    close()
    await eventually { dials.all.count == 2 }
    #expect(visit.shown?.letIn == true)
    #expect(pane.shape == shape)
    letGo.finish()
    await eventually { visit.shown?.ended == true }
    #expect(pane.shape == nil)
  }

  @Test(
    "a Mac opened from here keeps the version Echo there spoke, from its first picture, for an update's warning",
    .timeLimit(.minutes(1))
  )
  func keepsWireVersion() async throws {
    let (stage, preferences, host, close) = try await pairedStage()
    defer { close() }
    try await showPicture(on: stage, from: host)
    let id = try #require(stage.visit.shown?.choiceID)
    await eventually { preferences.shared.wireVersions[id] == Int(WireVersion.current) }
    #expect(preferences.lastOpened[id] != nil)
  }

  @Test(
    "with Start in Control on in Settings, a Mac's first picture comes controlled, and nothing is felt",
    .timeLimit(.minutes(1))
  )
  func startsInControl() async throws {
    let heard = HapticsHeard()
    let (stage, preferences, host, close) = try await pairedStage(heard: heard)
    defer { close() }
    preferences.startsInControl = true
    connect(stage)
    try await host.showPicture()
    await untilObserved { stage.visit.shown?.chrome.hasPicture == true }
    await MainActor.turn()
    #expect(stage.visit.shown?.chrome.mode == .controlling)
    #expect(heard.played.isEmpty)
  }

  @Test("a scene that goes away and back in one turn carries its visit on, dialling the Mac again")
  func awayAndBackAtOnce() async throws {
    let (dial, host, hostAgain, dials, close) = reconnecting()
    defer { close() }
    let (stage, _) = try await makeStage(paired: [studio], dial: dial)
    try await open(stage, at: host)
    stage.enter(.inactive)
    stage.enter(.background)
    stage.enter(.inactive)
    stage.enter(.active)
    try await hostAgain.letIn()
    await eventually { dials.all.count == 2 }
    #expect(stage.visit.shown?.ended == false)
  }

  @Test("back while the paused link still closes, it closes at once, and then the visit carries on over a new one")
  func backWhileClosing() async throws {
    let (dial, host, hostAgain, dials, close) = reconnecting()
    defer { close() }
    let closed = Recorder<Int>()
    let system = SystemLog()
    let (stage, _) = try await makeStage(paired: [studio], system: system, dial: dial)
    try await open(stage, at: host) { closed.record(1) }
    stage.enter(.inactive)
    stage.enter(.background)
    #expect(system.log.all == ["begin"])
    stage.enter(.inactive)
    stage.enter(.active)
    try await hostAgain.letIn()
    await eventually { dials.all.count == 2 }
    await eventually { !closed.all.isEmpty }
    await eventually { system.log.all == ["begin", "end"] }
    #expect(stage.visit.shown?.ended == false)
  }

  @Test("why Echo took control is said once, not again as the picture is back after Echo was left for a moment")
  func takenSaidOnce() async throws {
    let (dial, host, hostAgain, _, close) = reconnecting()
    defer { close() }
    let (stage, _) = try await makeStage(paired: [studio], dial: dial)
    try await showPicture(on: stage, from: host)
    stage.pane.input.keyChanged(true, for: stage)
    #expect(stage.visit.takeControl(for: .files))
    await untilObserved { stage.pane.lines.noteShown }
    stage.pane.hideNote()
    stage.enter(.background)
    stage.enter(.active)
    try await hostAgain.showPicture()
    await untilObserved { stage.visit.shown?.chrome.hasPicture == true && stage.visit.shown?.takenFor == .files }
    await MainActor.turn()
    #expect(!stage.pane.lines.noteShown)
  }

  @Test("a scale kept for a Mac opened again is shown at its first picture, though Echo was left before it came")
  func keepsScaleThroughAPause() async throws {
    let (dial, host, hostAgain, _, close) = reconnecting()
    defer { close() }
    let (stage, _) = try await makeStage(paired: [studio], dial: dial)
    stage.enter(.active)
    stage.open("Studio.local", called: "Studio", expecting: hostKey, at: .actual)
    try await host.letIn()
    await untilObserved { stage.visit.shown?.letIn == true }
    stage.enter(.background)
    stage.enter(.active)
    try await hostAgain.showPicture()
    await untilObserved { stage.visit.shown?.onStage == true }
    await untilObserved { stage.visit.shown?.chrome.scale == .actual }
  }

  @Test("a session starting again after a pause keeps a zoom of 250%, and the visit says it is neither Fit nor 100%")
  func keepsZoomThroughAPause() async throws {
    let (dial, host, hostAgain, _, close) = reconnecting()
    defer { close() }
    let (stage, _) = try await makeStage(paired: [studio], dial: dial)
    connect(stage)
    try await host.showPicture()
    await untilObserved { stage.visit.shown?.onStage == true }
    stage.pane.zoomed(to: .zoomed(2.5), middle: CGPoint(x: 0.5, y: 0.5))
    stage.enter(.background)
    #expect(stage.visit.shown?.chrome.dimmed == true)
    stage.enter(.active)
    try await hostAgain.showPicture()
    await untilObserved { stage.visit.shown?.chrome.dimmed == false }
    #expect(stage.pane.zoom == .zoomed(2.5))
    #expect(stage.visit.shown?.chrome.between == true)
  }

  @Test("the paused link closes at once when the system's time runs out before it has")
  func timeRunsOut() async throws {
    let closed = Recorder<Int>()
    let system = SystemLog()
    let (stage, _, host, close) = try await pairedStage(system: system)
    defer { close() }
    try await open(stage, at: host) { closed.record(1) }
    stage.enter(.background)
    let ranOut = try #require(system.ranOut.all.first)
    ranOut()
    #expect(system.log.all == ["begin", "end"])
    await eventually { !closed.all.isEmpty }
  }

  @Test("Open on the Mac a scene made again is already opening keeps the scale that Mac was left at")
  func openAgainKeepsScale() async throws {
    let (stage, _, host, close) = try await pairedStage()
    defer { close() }
    stage.enter(.active)
    stage.open("Studio.local", called: "Studio", expecting: hostKey, at: .actual)
    stage.open("Studio.local", called: "Studio", expecting: hostKey, at: nil)
    try await host.showPicture()
    await eventually { stage.visit.shown?.onStage == true }
    await eventually { stage.visit.shown?.chrome.scale == .actual }
  }

  @Test(
    "a Mac opened to control is controlled from its first picture, and felt, and one opened to watch is watched",
    .timeLimit(.minutes(1))
  )
  func opensControlling() async throws {
    for controls in [true, false] {
      let heard = HapticsHeard()
      let (stage, _, host, close) = try await pairedStage(heard: heard)
      defer { close() }
      stage.enter(.active)
      stage.open("Studio.local", called: "Studio", expecting: hostKey, at: nil, in: controls ? .controlling : nil)
      #expect(stage.visit.shown?.chrome.chosen != .controlling)
      try await host.showPicture()
      // Controlled in the same step the picture comes: a step later, the window would show it watched first.
      await eventually { stage.visit.shown?.onStage == true }
      #expect(stage.visit.shown?.chrome.chosen == (controls ? .controlling : .watching))
      await MainActor.turn()
      #expect(heard.played.isEmpty == !controls)
    }
  }

  @Test(
    "leaving a visit with a hardware Delete held lets it go by one let go, with no up of it after",
    .timeLimit(.minutes(1))
  )
  func leavingLetsGoOnce() async throws {
    let (stage, _, host, close) = try await pairedStage()
    defer { close() }
    try await showPicture(on: stage, from: host)
    let input = stage.pane.input
    input.keyChanged(true, for: stage)
    stage.visit.send(.control)
    await eventually { input.controlling }
    _ = input.began(.test(0x2A))
    stage.visit.disconnect()
    // The keys the Mac heard, by code and whether each went down, and the let goes, until the first.
    var heard: [String] = []
    while !heard.contains("let go") {
      switch try await host.input.receive() {
      case .key(let key):
        heard.append("\(key.code) \(key.down ? "down" : "up")")
      case .letGo:
        heard.append("let go")
      default:
        break
      }
    }
    let rest = Self.listen(host)
    #expect(await letGos(rest, untilDrained: stage) == 0)
    #expect(heard == ["\(KeyCode.delete) down", "let go"])
  }

  @Test(
    "going inactive and then to the background while controlling lets go of the Mac once",
    .timeLimit(.minutes(1))
  )
  func inactiveThenBackgroundLetsGoOnce() async throws {
    let (stage, _, host, close) = try await pairedStage()
    defer { close() }
    let heard = try await controlling(stage, at: host)
    stage.enter(.inactive)
    stage.enter(.background)
    #expect(await letGos(heard, untilDrained: stage, least: 1) == 1)
  }

  @Test(
    "what is typed just before the person leaves Echo is seen to the Mac, and none of it kept apart once they are back",
    .timeLimit(.minutes(1))
  )
  func leavingKeepsNothingApart() async throws {
    let (stage, _, host, close) = try await pairedStage()
    defer { close() }
    _ = try await controlling(stage, at: host)
    let input = stage.pane.input
    input.type("hello")
    stage.enter(.inactive)
    stage.enter(.background)
    input.focusStartsOver()
    input.draw(.studio(.controlling))
    #expect(input.typed.attempts.isEmpty)
  }

  @Test(
    "leaving a visit while controlling and then going inactive lets go of the Mac once",
    .timeLimit(.minutes(1))
  )
  func leaveThenInactiveLetsGoOnce() async throws {
    let (stage, _, host, close) = try await pairedStage()
    defer { close() }
    let heard = try await controlling(stage, at: host)
    stage.visit.disconnect()
    stage.enter(.inactive)
    #expect(await letGos(heard, untilDrained: stage, least: 1) == 1)
  }

  @Test(
    "giving control back, taking it and giving it back again with nothing sent between lets go each time",
    .timeLimit(.minutes(1))
  )
  func eachGivingBackLetsGo() async throws {
    let (stage, _, host, close) = try await pairedStage()
    defer { close() }
    let heard = try await controlling(stage, at: host)
    let input = stage.pane.input
    stage.visit.toggleControl()
    await eventually { !input.controlling }
    stage.visit.toggleControl()
    await eventually { input.controlling }
    stage.visit.toggleControl()
    await eventually { heard.all.filter(\.isLetGo).count == 2 }
    stage.visit.disconnect()
    #expect(await letGos(heard, untilDrained: stage) == 2)
  }

  @Test(
    "a visit only watched lets go of nothing as it is left",
    .timeLimit(.minutes(1))
  )
  func watchedLetsGoOfNothing() async throws {
    let (stage, _, host, close) = try await pairedStage()
    defer { close() }
    try await showPicture(on: stage, from: host)
    stage.pane.input.keyChanged(true, for: stage)
    let heard = Self.listen(host)
    stage.visit.disconnect()
    #expect(await letGos(heard, untilDrained: stage) == 0)
  }

  @Test("neither the scene nor what is over the picture undoes the other: it is seen only while both let it")
  func sights() async throws {
    let (stage, _, _, close) = try await pairedStage()
    defer { close() }
    let sight = { stage.visit.state.sight }
    stage.see(.unseen)
    #expect(sight() == .unseen)
    stage.enter(.inactive)
    stage.enter(.active)
    #expect(sight() == .unseen)
    stage.enter(.inactive)
    stage.see(.still)
    #expect(sight() == .unseen && !stage.pane.isSeen)
    stage.enter(.active)
    #expect(sight() == .still && stage.pane.isSeen)
    stage.see(.seen)
    #expect(sight() == .seen)
  }

  @Test("a visit left is kept until the scene is back: soon it carries on, and after fifteen minutes it ends")
  func keptUntilBack() async throws {
    let (stage, preferences, host, close) = try await pairedStage()
    defer { close() }
    let studioMac = AnsweringMac(host)
    try await open(stage, answeredBy: studioMac)
    stage.enter(.background)
    #expect(preferences.left?.choiceID == stage.visit.shown?.choiceID)
    // The paused session lets go once its last copy has had its time; then nothing hears the clock but the scene's
    // count, so the fifteen minutes may pass at once.
    await clock.pass(.seconds(1), answeredBy: studioMac)
    await eventually { stage.visit.drainingVisits == 0 }
    clock.advance(by: .seconds(15 * 60))
    stage.enter(.active)
    #expect(stage.visit.shown == nil)
    #expect(preferences.left == nil)
  }

  @Test(
    "back after some minutes the visit is made again to watch, and keeps how long it was and that control went",
    .timeLimit(.minutes(1))
  )
  func backToWatch() async throws {
    let (stage, preferences, host, close) = try await pairedStage()
    defer { close() }
    try await showPicture(on: stage, from: host)
    stage.pane.input.keyChanged(true, for: stage)
    stage.visit.send(.control)
    await eventually { stage.pane.input.controlling }
    stage.enter(.background)
    clock.advance(by: .seconds(6 * 60))
    stage.enter(.active)
    let shown = try #require(stage.visit.shown)
    #expect(shown.chrome.chosen == .watching)
    #expect(stage.pane.lines.away == AwayReturn(serial: shown.serial, away: .seconds(361), gaveBack: true))
    #expect(preferences.left == nil)
    stage.visit.disconnect()
  }

  @Test(
    "back soon, a visit's on-screen keyboard is still to come back; back after some minutes, it went with control",
    .timeLimit(.minutes(1)),
    arguments: [(away: Duration.seconds(5), back: true), (.seconds(6 * 60), false)]
  )
  func keyboardBackWithVisit(away: Duration, back: Bool) async throws {
    let (stage, _, host, close) = try await pairedStage()
    defer { close() }
    _ = try await controlling(stage, at: host)
    let input = stage.pane.input
    input.toggleKeyboard()
    stage.enter(.background)
    clock.advance(by: away)
    stage.enter(.active)
    #expect(!input.typing)
    #expect(input.keyboardAsked == back)
    stage.visit.disconnect()
  }

  @Test("a visit left is kept by the device's date as the scene went, not as the visit opened")
  func leftAsTheSceneWent() async throws {
    let elapsed = clock.elapsed()
    let (stage, preferences, host, close) = try await pairedStage {
      MobileSeams.testDate.addingTimeInterval(elapsed() / .seconds(1))
    }
    defer { close() }
    let studioMac = AnsweringMac(host)
    try await open(stage, answeredBy: studioMac)
    let opened = MobileSeams.testDate.addingTimeInterval(elapsed() / .seconds(1))
    clock.advance(by: .seconds(30))
    stage.enter(.background)
    #expect(preferences.left?.at == opened.addingTimeInterval(30))
  }

  @Test("the picture stays under Control Center or a notification, and hides only as the scene goes to the background")
  func pictureHidesOnlyInTheBackground() async throws {
    let (stage, _, host, close) = try await pairedStage()
    defer { close() }
    try await open(stage, at: host)
    stage.enter(.inactive)
    #expect(!stage.pane.metalLayer.isHidden)
    stage.enter(.background)
    #expect(stage.pane.metalLayer.isHidden)
    stage.enter(.inactive)
    stage.enter(.active)
    #expect(!stage.pane.metalLayer.isHidden)
  }

  @Test("the visit kept as left is forgotten as it carries on, and as the person leaves it")
  func forgottenAsItGoesOn() async throws {
    let (stage, preferences, host, close) = try await pairedStage()
    defer { close() }
    try await open(stage, at: host)
    stage.enter(.background)
    stage.enter(.active)
    #expect(preferences.left == nil)
    stage.enter(.background)
    #expect(preferences.left != nil)
    stage.visit.disconnect()
    await eventually { preferences.left == nil }
  }

  @Test("a minute inactive pauses the visit, and a scene back sooner keeps it as it was")
  func inactiveForAMinute() async throws {
    let system = SystemLog()
    let (stage, preferences, host, close) = try await pairedStage(system: system)
    defer { close() }
    let studioMac = AnsweringMac(host)
    try await open(stage, answeredBy: studioMac)
    // The visit's own waits beside the session's: the moment before Connecting would have shown, and the time
    // Connecting may take before it says what to check, as this Mac sends no picture. The minute inactive joins them.
    await clock.untilSession(asleepBeside: Visit.connectingDelay, VisitWait.stillConnecting)
    stage.enter(.inactive)
    await clock.until(asleep: SceneRule.inactiveLimit)
    // The Mac answers as the minute passes, so the session hears no silence.
    await clock.pass(.seconds(59), answeredBy: studioMac)
    stage.enter(.active)
    await clock.pass(.seconds(1), answeredBy: studioMac)
    #expect(system.log.all.isEmpty)
    #expect(stage.visit.shown?.letIn == true)
    stage.enter(.inactive)
    await clock.until(asleep: SceneRule.inactiveLimit)
    await clock.pass(.seconds(60), answeredBy: studioMac)
    await eventually { preferences.left != nil }
    #expect(system.log.all == ["begin"])
  }

  @Test("More swaps the shortcut keys in, the keys that send nothing stop there, and the row hiding swaps them back")
  func rowSwap() async throws {
    let (stage, _) = try await makeStage()
    stage.keys(.press(.more))
    #expect(stage.pane.input.row.swapped)
    stage.keys(.press(.paste))
    stage.keys(.lift(.more))
    #expect(stage.pane.input.row.swapped)
    stage.keys(.press(.allKeys))
    #expect(stage.pane.input.row.allKeys)
    stage.keys(.closeAllKeys)
    #expect(!stage.pane.input.row.allKeys)
    stage.row(shows: false)
    #expect(!stage.pane.input.row.swapped)
  }

  @Test("Paste among the shortcut keys pastes what was copied here, as the row's Paste does")
  func shortcutPaste() async throws {
    let (stage, _) = try await makeStage()
    let sent = controlling(stage)
    stage.keys(.press(.macCommand(.paste)))
    stage.keys(.lift(.macCommand(.paste)))
    #expect(stage.pane.rowTip == KeyRowPresenter.pasteMissedTip(.nothing, here: .iPad, mac: ""))
    #expect(sent.all.isEmpty)
  }

  @Test("the panel's Paste chosen reads what was copied here once and pastes it once, and later keys read nothing")
  func panelPasteOnce() async throws {
    let (stage, board, sent) = try await panelWithCopy()
    stage.keys(.showCommands)
    stage.keys(.command(.paste))
    let text = try #require(ClipboardText("hello"))
    await eventually { sent.all.count == 2 }
    #expect(try sent.all == [.paste(text), .key(KeyCode.v, false)])
    #expect(board.reads == 1)
    stage.keys(.press(.escape))
    stage.keys(.lift(.escape))
    await settle(turns: 100)
    #expect(board.reads == 1)
    let pasted = try InputMessage.paste(text)
    #expect(sent.all.filter { $0 == pasted }.count == 1)
  }

  @Test(
    "⌘ held and slid onto the panel's Paste pastes once as it lifts, and reads and sends nothing if the system took its touch first",
    arguments: [false, true]
  )
  func panelPasteSlidOnto(taken: Bool) async throws {
    let (stage, board, sent) = try await panelWithCopy()
    stage.keys(.press(.command))
    stage.keys(.moved(.command, CGPoint(x: 10, y: 10)))
    await clock.until(asleep: CommandPanel.hold)
    clock.advance(by: CommandPanel.hold)
    await eventually { stage.pane.input.row.commands != nil }
    stage.keys(.commandsLaidOut([.paste: CGRect(x: 0, y: -100, width: 90, height: 70)]))
    stage.keys(.moved(.command, CGPoint(x: 40, y: -60)))
    #expect(stage.pane.input.row.under == .paste)
    let ends: [KeyRowEvent] = taken ? [.cancel(.command), .lift(.command)] : [.lift(.command), .cancel(.command)]
    for end in ends {
      stage.keys(end)
    }
    let held: [InputMessage] = try [.key(KeyCode.leftCommand, true, .command), .key(KeyCode.leftCommand, false)]
    if taken {
      #expect(board.reads == 0)
      #expect(sent.all == held)
      #expect(stage.pane.input.row.commands != nil)
      #expect(stage.pane.input.row.under == nil)
    } else {
      let text = try #require(ClipboardText("hello"))
      #expect(board.reads == 1)
      #expect(try sent.all == held + [.paste(text), .key(KeyCode.v, false)])
      #expect(stage.pane.input.row.commands == nil)
    }
  }

  @Test("the panel closed with nothing chosen reads nothing and sends nothing, and its Undo goes once with no read")
  func panelClosedOrUndo() async throws {
    let (stage, board, sent) = try await panelWithCopy()
    stage.keys(.showCommands)
    stage.keys(.closeCommands)
    #expect(sent.all.isEmpty)
    stage.keys(.showCommands)
    stage.keys(.command(.undo))
    await settle(turns: 100)
    #expect(board.reads == 0)
    let undo = try #require(TypedText("z"))
    #expect(sent.all.filter { $0 == .text(undo) }.count == 1)
    #expect(stage.pane.input.row.commands == nil)
  }

  @Test("a shortcut of the person's own that is ⌘V pastes what was copied here, as the row's Paste does")
  func savedPasteShortcut() async throws {
    let (stage, preferences) = try await makeStage()
    let paste = RowShortcut(id: "p", name: "", modifiers: .command, key: .character("v"))
    preferences.keyRow = KeyRowChoice(shortcuts: [paste])
    let sent = controlling(stage)
    stage.keys(.press(.shortcut("p")))
    stage.keys(.lift(.shortcut("p")))
    #expect(stage.pane.rowTip == KeyRowPresenter.pasteMissedTip(.nothing, here: .iPad, mac: ""))
    #expect(sent.all.isEmpty)
  }

  @Test("the row's Paste with nothing to send shows why, not the paste tip, and sends nothing")
  func pasteMissedTip() async throws {
    let (stage, preferences) = try await makeStage()
    let sent = controlling(stage)
    stage.keys(.press(.paste))
    stage.keys(.lift(.paste))
    #expect(stage.pane.rowTip == KeyRowPresenter.pasteMissedTip(.nothing, here: .iPad, mac: ""))
    #expect(sent.all.isEmpty)
    #expect(preferences.pasteTips == 0)
  }

  @Test("the row's Paste held back after typing a pause kept apart says why, until it is asked for again and goes")
  func pasteAfterKeptTip() async throws {
    let (_, pasteboard) = copied("hunter2")
    let (stage, preferences) = try await makeStage(pasteboard: pasteboard)
    preferences.pasteTips = 1
    _ = controlling(stage, reading: true)
    let input = stage.pane.input
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
    input.draw(.studio(.controlling) { .reconnecting($0) })
    input.type("theis")
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 2))
    input.draw(.studio(.controlling))
    for tip in [KeyRowPresenter.pasteAfterKeptTip(mac: ""), nil] {
      stage.keys(.press(.paste))
      stage.keys(.lift(.paste))
      #expect(stage.pane.rowTip == tip)
    }
  }

  @Test(
    "a ⌘V that sent nothing says why over the row while it shows, and at the picture's foot in its tip's place while it is away"
  )
  func pasteMissedWhereSeen() async throws {
    let (stage, _) = try await makeStage()
    _ = controlling(stage)
    let why = ViewerWords.pasteMissedLine(.marked, here: .iPad, mac: "")
    stage.row(shows: true)
    stage.pane.events.pasteMissed(.marked)
    #expect(stage.pane.rowTip == KeyRowPresenter.pasteMissedTip(.marked, here: .iPad, mac: ""))
    #expect(stage.visit.state.passingNote == nil)
    stage.row(shows: false)
    stage.pane.events.pasteMissed(.marked)
    #expect(stage.pane.rowTip == nil)
    #expect(stage.visit.state.passingNote == why)
  }

  @Test("the row's Paste with nothing to send plays its key's tap, then a warning")
  func pasteMissedWarns() async throws {
    let heard = HapticsHeard()
    let (stage, _) = try await makeStage(heard: heard)
    _ = controlling(stage)
    stage.keys(.press(.paste))
    stage.keys(.lift(.paste))
    #expect(heard.played == [.light, .warning])
  }

  @Test("a key of the row plays one tap for its touch, also where its press waits for the lift, and none for VoiceOver")
  func rowKeyTaps() async throws {
    let heard = HapticsHeard()
    let (stage, _) = try await makeStage(heard: heard)
    _ = controlling(stage)
    stage.keys(.landed(.tab))
    clock.advance(by: .milliseconds(300))
    stage.keys(.press(.tab))
    stage.keys(.lift(.tab))
    stage.keys(.activate(.escape))
    #expect(heard.played == [.light])
  }

  @Test("a key of the row plays nothing while the person keeps haptics off, and plays again once they turn them on")
  func rowKeyFollowsChoice() async throws {
    let heard = HapticsHeard()
    let (stage, preferences) = try await makeStage(heard: heard)
    _ = controlling(stage)
    preferences.haptics = false
    stage.keys(.landed(.tab))
    stage.keys(.press(.tab))
    stage.keys(.lift(.tab))
    #expect(heard.played.isEmpty)
    preferences.haptics = true
    clock.advance(by: .seconds(1))
    stage.keys(.landed(.tab))
    stage.keys(.press(.tab))
    stage.keys(.lift(.tab))
    #expect(heard.played == [.light])
  }

  @Test("a Mac that never answers the open is felt once as failed, and not with Haptics off", arguments: [true, false])
  func unansweredFails(haptics: Bool) async throws {
    let heard = HapticsHeard()
    let (stage, preferences) = try await makeStage(
      heard: heard,
      dial: { _, _, _, _, _ throws(LinkError) in
        throw .unreachable("Studio")
      }
    )
    preferences.haptics = haptics
    connect(stage)
    await eventually { stage.visit.shown?.ended == true }
    await MainActor.turn()
    #expect(heard.played == (haptics ? [.error] : []))
  }

  @Test(
    "taking control is felt firmly and giving it back softly",
    .timeLimit(.minutes(1))
  )
  func switchesFelt() async throws {
    let heard = HapticsHeard()
    let (stage, _, host, close) = try await pairedStage(heard: heard)
    defer { close() }
    try await showPicture(on: stage, from: host)
    #expect(heard.played.isEmpty)
    stage.visit.send(.control)
    await eventually { heard.played == [.medium] }
    stage.visit.send(.watch)
    await eventually { heard.played == [.medium, .soft] }
  }

  @Test("the missed paste tip's button pastes what the Mac holds with a plain ⌘V, and goes")
  func pasteMacCopyFromTip() async throws {
    let (stage, _) = try await makeStage()
    let sent = controlling(stage)
    stage.keys(.activate(.paste))
    stage.keys(.pasteMacCopy)
    #expect(stage.pane.rowTip == nil)
    #expect(try sent.all == [.key(KeyCode.v, true, .command), .key(KeyCode.v, false)])
  }

  @Test("the tip's ✕ puts it away and pastes nothing")
  func tipCloses() async throws {
    let (stage, _) = try await makeStage()
    let sent = controlling(stage)
    stage.keys(.activate(.paste))
    #expect(stage.pane.rowTip != nil)
    stage.keys(.closeTip)
    #expect(stage.pane.rowTip == nil)
    #expect(sent.all.isEmpty)
  }

  @Test("a tap on the arrows says once to slide on them, and never to a person who has slid on them")
  func arrowsTaught() async throws {
    for slides in [false, true] {
      let (stage, _) = try await makeStage()
      _ = controlling(stage)
      if slides {
        stage.keys(.press(.arrows))
        stage.keys(.slide(CGSize(width: 20, height: 0)))
        stage.keys(.lift(.arrows))
      }
      stage.keys(.press(.arrows))
      stage.keys(.slide(.zero))
      stage.keys(.lift(.arrows))
      #expect((stage.pane.rowTip == KeyRowPresenter.arrowsTip) == !slides)
      stage.keys(.closeTip)
      stage.keys(.press(.arrows))
      stage.keys(.lift(.arrows))
      #expect(stage.pane.rowTip == nil)
    }
  }

  @Test("the row's Paste while watching shows no tip")
  func pasteWatchingNoTip() async throws {
    let (stage, _) = try await makeStage()
    stage.keys(.press(.paste))
    stage.keys(.lift(.paste))
    #expect(stage.pane.rowTip == nil)
  }

  @Test("Use Touch is kept for the visit's Mac, and switching back to what Settings gives leaves it following Settings")
  func modeKeyKept() async throws {
    let (stage, preferences, host, close) = try await pairedStage()
    defer { close() }
    try await open(stage, at: host)
    stage.pane.room(PictureRoom(whole: CGSize(width: 1366, height: 954)))
    let mac = try #require(stage.visit.shown?.choiceID)
    #expect(stage.pane.input.touchMode == .trackpad)
    stage.switchPointing()
    #expect(stage.pane.input.touchMode == .touch)
    #expect(preferences.pointing[mac] == .touch)
    stage.switchPointing()
    #expect(stage.pane.input.touchMode == .trackpad)
    #expect(preferences.pointing[mac] == nil)
  }

  @Test("a Mac opened again has fingers point, and type in Line, as the person last chose there")
  func choicesKeptForTheMac() async throws {
    let (stage, preferences, host, close) = try await pairedStage()
    defer { close() }
    preferences.pointingDefault = .touch
    preferences.pointing = [studio.choiceID: .trackpad]
    preferences.lineTyping = true
    preferences.lines = [studio.choiceID]
    try await open(stage, at: host)
    stage.pane.room(PictureRoom(whole: CGSize(width: 1000, height: 600)))
    stage.pane.input.typing = true
    #expect(stage.pane.input.touchMode == .trackpad)
    #expect(stage.pane.input.line)
  }

  @Test("a zoom the person comes to is kept for the visited Mac's display, which shows at it again after another")
  func zoomKeptThroughTheVisit() async throws {
    let (stage, _, host, close) = try await pairedStage()
    defer { close() }
    try await open(stage, at: host)
    let middle = CGPoint(x: 0.25, y: 0.5)
    stage.pane.show(display: .retina14)
    stage.pane.zoomed(to: .zoomed(1), middle: middle)
    stage.pane.show(display: .screen(2, width: 1920, height: 1080))
    #expect(stage.pane.zoom == .fit)
    stage.pane.show(display: .retina14)
    #expect(stage.pane.zoom == .zoomed(1))
    #expect(stage.pane.middle == middle)
  }

  @Test("a system key asks the Mac for its action as it lands, and its lift sends nothing")
  func systemKeySends() async throws {
    let (stage, _) = try await makeStage()
    let sent = controlling(stage)
    stage.keys(.press(.missionControl))
    stage.keys(.lift(.missionControl))
    #expect(sent.all == [.systemAction(SystemActionRequest(.missionControl))])
  }

  @Test("the gesture tip shows once on this device, the first time control starts by touch")
  func gestureTipOnce() async throws {
    let (stage, preferences) = try await makeStage()
    let input = stage.pane.input
    _ = controlling(stage)
    input.draw(.studio(.watching))
    input.tap(Click.primary, at: .zero, in: CGSize(width: 100, height: 100), time: .zero)
    input.draw(.studio(.controlling))
    await eventually { stage.pane.lines.gestureTip }
    #expect(preferences.gestureTipShown)
    // The tip's own wait, before it goes.
    await clock.until(asleep: Motion.noteHold)
    clock.advance(by: Motion.noteHold)
    await eventually { !stage.pane.lines.gestureTip }
    input.draw(.studio(.watching))
    input.draw(.studio(.controlling))
    await settle(turns: 100)
    #expect(!stage.pane.lines.gestureTip)
  }

  @Test("the trackpad's lesson begins the first time the room is a trackpad, and once skipped it is kept done")
  func lessonOnce() async throws {
    let (stage, preferences) = try await makeStage()
    let input = stage.pane.input
    _ = controlling(stage)
    #expect(input.lesson == nil)
    input.touchMode = .trackpad
    await eventually { input.lesson != nil }
    #expect(stage.pane.lines.noteShown)
    #expect(!preferences.trackpadLessonDone)
    input.skipLesson()
    await eventually { preferences.trackpadLessonDone }
    input.touchMode = .touch
    input.touchMode = .trackpad
    await settle(turns: 100)
    #expect(input.lesson == nil)
  }

  @Test(
    "after a click the trackpad's lesson begins as a finger uses the pad, each time until it is done",
    .timeLimit(.minutes(1))
  )
  func lessonWaitsForAFinger() async throws {
    let (stage, preferences) = try await makeStage()
    let input = stage.pane.input
    _ = controlling(stage)
    input.touchMode = .trackpad
    for _ in 0..<2 {
      input.press(Click.primary, at: .zero, in: picture, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
      input.release(Click.primary, at: .zero, in: picture)
      await MainActor.turn()
      #expect(!input.practising)
      input.tap(Click.primary, at: .zero, in: picture, time: .zero)
      await untilObserved { input.practising }
    }
    #expect(!preferences.trackpadLessonDone)
  }

  @Test("once asked for the trackpad's lesson begins after a click too", .timeLimit(.minutes(1)))
  func lessonAskedFor() async throws {
    let (stage, _) = try await makeStage()
    let input = stage.pane.input
    _ = controlling(stage)
    input.press(Click.primary, at: .zero, in: picture, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
    input.release(Click.primary, at: .zero, in: picture)
    input.lessonAgain()
    input.touchMode = .trackpad
    await untilObserved { stage.pane.lines.noteShown }
    #expect(input.practising)
  }

  @Test("the lesson's note shows as the lesson comes, and not again as a step passes", .timeLimit(.minutes(1)))
  func lessonNoteOnce() async throws {
    let (stage, _) = try await makeStage()
    let input = stage.pane.input
    _ = controlling(stage)
    input.touchMode = .trackpad
    await untilObserved { stage.pane.lines.noteShown }
    await clock.until(asleep: Motion.noteHold)
    clock.advance(by: Motion.noteHold)
    await untilObserved { !stage.pane.lines.noteShown }
    let slide = CGPoint(x: TrackpadLesson.moveTravel, y: 0)
    input.pointerMoved(
      FingerMove(travel: slide, speed: 50, time: .zero, display: picture, room: picture.width),
      in: picture
    )
    #expect(input.lessonStep == .click)
    await MainActor.turn()
    #expect(!stage.pane.lines.noteShown)
  }

  @Test("the picture's facts carry the lesson's step only while the pad practises it, and the room as laid out")
  func pictureFactsLesson() async throws {
    let (stage, _) = try await makeStage()
    let (pane, input) = (stage.pane, stage.pane.input)
    _ = controlling(stage)
    #expect(pane.pictureFacts.lesson == nil)
    #expect(!pane.pictureFacts.trackpadRoom)
    input.touchMode = .trackpad
    await eventually { input.lessonStep != nil }
    let facts = pane.pictureFacts
    #expect(facts.trackpadRoom)
    #expect(input.practising)
    #expect(facts.lesson == .move)
    // Watching, the lesson's step stays, but the pad takes no fingers, so it isn't practised.
    input.draw(.studio(.watching))
    #expect(input.lessonStep == .move)
    #expect(!input.practising)
    #expect(pane.pictureFacts.lesson == nil)
    #expect(facts.shape == pane.shape)
    #expect(facts.lines == pane.lines)
    #expect(facts.footCover == pane.covered.bottom)
  }

  @Test("a scene made again takes the visit it left within fifteen minutes, and forgets it either way")
  func takesLeft() async throws {
    let (stage, preferences) = try await makeStage()
    let now = Date(timeIntervalSinceReferenceDate: 786_000_000)
    preferences.left = StageLeft(choiceID: "studio.local", scale: .actual, at: now.addingTimeInterval(-60))
    #expect(stage.takeLeft(now: now)?.scale == .actual)
    #expect(preferences.left == nil)
    preferences.left = StageLeft(choiceID: "studio.local", scale: .actual, at: now.addingTimeInterval(-901))
    #expect(stage.takeLeft(now: now) == nil)
    #expect(preferences.left == nil)
  }

  @Test("a hot iPad caps the visit at 15, and lifts it a step a minute as it cools")
  func capsAndCools() async throws {
    let script = SignalScript()
    let (stage, _, host, close) = try await pairedStage(signals: script.signals)
    defer { close() }
    #expect(script.follows == 0)
    let studioMac = AnsweringMac(host)
    try await open(stage, answeredBy: studioMac)
    await eventually { script.isFollowed }
    script.say { $0.heat = .hot }
    await eventually { studioMac.caps == [.fifteen] }
    // Before it cools, the visit's own waits pass: the moment before Connecting would have shown, then the time
    // Connecting may take before it says what to check, as this Mac sends no picture. The Mac answers as the clock
    // moves, so the session hears no silence however far it goes.
    await clock.untilSession(asleepBeside: Visit.connectingDelay, VisitWait.stillConnecting)
    await clock.pass(VisitWait.stillConnecting, answeredBy: studioMac)
    script.say { $0.heat = .cool }
    // The wait for each step down joins the session's.
    await clock.until(asleep: HeatSteps.stepDown)
    await clock.pass(HeatSteps.stepDown - .seconds(1), answeredBy: studioMac)
    #expect(studioMac.caps == [.fifteen])
    await clock.pass(.seconds(1), answeredBy: studioMac)
    await eventually { studioMac.caps == [.fifteen, .thirty] }
    await clock.until(asleep: HeatSteps.stepDown)
    await clock.pass(HeatSteps.stepDown, answeredBy: studioMac)
    await eventually { studioMac.caps == [.fifteen, .thirty, .sixty] }
  }

  @Test("Low Power Mode lets the screen sleep after the device's Low Power Mode quiet time")
  func lowPowerQuietTime() async throws {
    let script = SignalScript()
    let kind = DeviceKind(
      here: .iPad,
      defaultName: "iPad",
      icon: .iPad,
      quiet: ScreenQuiet(usual: .seconds(300), lowPower: .seconds(30)),
      heatAhead: 0,
      menuBar: true
    )
    let (stage, _, host, close) = try await pairedStage(signals: script.signals, kind: kind)
    defer { close() }
    try await open(stage, at: host)
    await eventually { script.isFollowed }
    #expect(stage.visit.screenQuiet == nil)
    script.say { $0.lowPowerMode = true }
    await eventually { stage.visit.screenQuiet == .seconds(30) }
    script.say { $0.lowPowerMode = false }
    await eventually { stage.visit.screenQuiet == .seconds(300) }
  }

  @Test("the device's signals stop as the visit pauses and start again as it resumes")
  func signalsFollowTheVisit() async throws {
    let (dial, host, hostAgain, _, close) = reconnecting()
    defer { close() }
    let script = SignalScript()
    let (stage, _) = try await makeStage(paired: [studio], signals: script.signals, dial: dial)
    stage.enter(.active)
    await settle(turns: 100)
    #expect(script.follows == 0)
    try await open(stage, at: host)
    await eventually { script.isFollowed }
    stage.enter(.background)
    await eventually { !script.isFollowed }
    #expect(script.follows == 1)
    stage.enter(.active)
    try await hostAgain.letIn()
    await eventually { script.isFollowed }
    #expect(script.follows == 2)
    stage.visit.disconnect()
    await eventually { !script.isFollowed }
    #expect(script.follows == 2)
  }

  @Test(
    "the device goes unwatched through a pause, whether the stage saw its visit begin before the pause or after",
    arguments: [true, false]
  )
  func unwatchedThroughPause(sawBegin: Bool) async throws {
    let followed = FollowedSignals()
    let (stage, _, _, close) = try await pairedStage(signals: followed.signals)
    defer { close() }
    connect(stage)
    let told = followed.told
    if sawBegin {
      await told.until { !told.all.isEmpty }
      #expect(followed.told.all == [true])
    }
    stage.enter(.background)
    if sawBegin {
      await told.until { told.all.count == 2 }
    } else {
      await MainActor.turn()
    }
    #expect(followed.told.all == (sawBegin ? [true, false] : []))
    stage.enter(.active)
    #expect(followed.told.last == true)
  }

  @Test("no step down is taken while nobody watches the device, even as Save Energy is turned off and on")
  func noStepDownUnwatched() async throws {
    let script = SignalScript()
    let (stage, preferences, host, closeFirst) = try await pairedStage(signals: script.signals)
    defer { closeFirst() }
    try await open(stage, at: host)
    await eventually { script.isFollowed }
    script.say { $0.heat = .hot }
    await eventually { stage.visit.frameCap == .fifteen }
    script.say { $0.heat = .cool }
    await clock.until(asleep: HeatSteps.stepDown)
    stage.enter(.background)
    await eventually { !script.isFollowed }
    clock.advance(by: HeatSteps.stepDown + .seconds(30))
    await settle(turns: 100)
    #expect(stage.visit.frameCap == .fifteen)
    preferences.saveEnergy = false
    preferences.saveEnergy = true
    await settle(turns: 100)
    clock.advance(by: .seconds(1))
    await settle(turns: 100)
    #expect(stage.visit.frameCap == .fifteen)
  }

  @Test("turning Save Energy off lifts the cap at once")
  func saveEnergyOff() async throws {
    let script = SignalScript()
    let caps = Recorder<FrameCap>()
    let (stage, preferences, host, close) = try await pairedStage(signals: script.signals)
    defer { close() }
    try await open(stage, at: host, caps: caps)
    await eventually { script.isFollowed }
    script.say { $0.lowPowerMode = true }
    await eventually { caps.all == [.thirty] }
    preferences.saveEnergy = false
    await eventually { caps.all == [.thirty, .sixty] }
    preferences.saveEnergy = true
    await eventually { caps.all == [.thirty, .sixty, .thirty] }
  }

  @Test("a metered network and Low Data Mode reach the sound's profile while the picture's steps stay as they were")
  func soundNetwork() async throws {
    let script = SignalScript()
    let (stage, preferences, host, close) = try await pairedStage(signals: script.signals)
    defer { close() }
    try await open(stage, at: host)
    await eventually { script.isFollowed }
    #expect(stage.visit.soundNetwork == SoundNetwork())
    script.say { $0.metered = true }
    await eventually { stage.visit.soundNetwork == SoundNetwork(metered: true) }
    #expect(stage.visit.frameCap == nil)
    #expect(stage.visit.shown?.chrome.saving == nil)
    script.say { $0.lowDataMode = true }
    await eventually { stage.visit.soundNetwork == SoundNetwork(metered: true, lowData: true) }
    await eventually { stage.visit.frameCap == .thirty }
    preferences.saveEnergy = false
    await eventually { stage.visit.soundNetwork == SoundNetwork(metered: true) }
    await eventually { stage.visit.frameCap == .sixty }
    // With Save Energy off the steps stay as they are while the network changes, and only the sound's profile follows.
    script.say { $0.metered = false }
    await eventually { stage.visit.soundNetwork == SoundNetwork() }
    #expect(stage.visit.frameCap == .sixty)
  }

  @Test("coming to the front again and again while a visit is under way follows the device once")
  func repeatedForeground() async throws {
    let script = SignalScript()
    let (stage, _, host, close) = try await pairedStage(signals: script.signals)
    defer { close() }
    try await open(stage, at: host)
    await eventually { script.isFollowed }
    stage.enter(.active)
    stage.enter(.inactive)
    stage.enter(.active)
    stage.enter(.active)
    await settle(turns: 100)
    #expect(script.follows == 1)
    #expect(script.stops == 0)
  }

  @Test("another Mac opened in place of the visit while the heat cools keeps the one follow and the step's wait")
  func replacedWhileCooling() async throws {
    let (first, host, closeFirst) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { closeFirst() }
    let script = SignalScript()
    let dials = Recorder<Int>()
    let dial: ViewerSession.Dial = { _, name, _, _, limit throws(LinkError) in
      dials.record(1)
      guard dials.all.count == 1 else {
        // Nobody answers the other Mac's dial, until its visit gives it up.
        try? await ManualClock.never(limit)
        throw .unreachable(name)
      }
      return first
    }
    let (stage, _) = try await makeStage(paired: [studio], signals: script.signals, dial: dial)
    try await open(stage, at: host)
    await eventually { script.isFollowed }
    script.say { $0.heat = .hot }
    await eventually { stage.visit.frameCap == .fifteen }
    script.say { $0.heat = .cool }
    await clock.until(asleep: HeatSteps.stepDown)
    let serial = stage.visit.shown?.serial
    // The new visit is under way from its first dial, which the test never answers.
    stage.visit.connect(to: "Office.local", called: "Office", expecting: KeyHash.sample("Office"))
    await eventually { stage.visit.shown.map { $0.serial != serial && !$0.ended } == true }
    await settle(turns: 100)
    #expect(script.follows == 1)
    #expect(script.stops == 0)
    #expect(stage.visit.frameCap == .fifteen)
    clock.advance(by: HeatSteps.stepDown)
    await eventually { stage.visit.frameCap == .thirty }
    #expect(script.follows == 1)
  }

  @Test("a Mac opened an hour after a hot visit, on an iPad long cool, is not capped")
  func coolsWhileNobodyWatches() async throws {
    let (dial, host, hostAgain, _, close) = reconnecting()
    defer { close() }
    let script = SignalScript()
    let (stage, _) = try await makeStage(paired: [studio], signals: script.signals, dial: dial)
    try await open(stage, at: host)
    await eventually { script.isFollowed }
    script.say { $0.heat = .hot }
    await eventually { stage.visit.frameCap == .fifteen }
    stage.visit.disconnect()
    await eventually { !script.isFollowed }
    clock.advance(by: .seconds(3_600))
    script.say { $0.heat = .cool }
    let caps = Recorder<FrameCap>()
    stage.visit.connect(to: "Studio.local", called: "Studio", expecting: hostKey)
    try await hostAgain.letIn(caps: caps)
    await eventually { stage.visit.frameCap == .sixty }
    await eventually { stage.visit.shown?.letIn == true }
    await settle(turns: 100)
    #expect(stage.visit.shown?.chrome.saving == nil)
    #expect(caps.all.isEmpty)
  }

  private func pairedStage(
    system: SystemLog = SystemLog(),
    signals: DeviceSignals = .cool,
    kind: DeviceKind = .iPad,
    heard: HapticsHeard? = nil,
    now: @escaping @MainActor @Sendable () -> Date = { MobileSeams.testDate }
  ) async throws -> (StageController, MobilePreferences, Link, @Sendable () -> Void) {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    do {
      let (stage, preferences) = try await makeStage(
        paired: [studio],
        system: system,
        signals: signals,
        kind: kind,
        heard: heard,
        now: now
      ) { _, _, _, _, _ throws(LinkError) in link }
      return (stage, preferences, host, close)
    } catch {
      close()
      throw error
    }
  }

  private func reconnecting() -> (ViewerSession.Dial, Link, Link, Recorder<Int>, @Sendable () -> Void) {
    let (first, host, closeFirst) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let (second, hostAgain, closeSecond) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let dials = Recorder<Int>()
    let dial: ViewerSession.Dial = { _, _, _, _, _ throws(LinkError) in
      dials.record(1)
      return dials.all.count == 1 ? first : second
    }
    let close: @Sendable () -> Void = {
      closeFirst()
      closeSecond()
    }
    return (dial, host, hostAgain, dials, close)
  }

  private func connect(_ stage: StageController) {
    stage.enter(.active)
    stage.visit.connect(to: "Studio.local", called: "Studio", expecting: hostKey)
  }

  // Opens Studio on the stage, its scene active, and waits until Studio lets it in.
  private func open(
    _ stage: StageController,
    at host: Link,
    caps: Recorder<FrameCap>? = nil,
    closed: @escaping @Sendable () -> Void = {}
  ) async throws {
    connect(stage)
    try await host.letIn(caps: caps, closed: closed)
    await eventually { stage.visit.shown?.letIn == true }
  }

  // Opens Studio on the stage, `mac` letting it in and answering from then on.
  private func open(_ stage: StageController, answeredBy mac: AnsweringMac) async throws {
    connect(stage)
    try await mac.letIn()
    await eventually { stage.visit.shown?.letIn == true }
  }

  private func showPicture(on stage: StageController, from host: Link) async throws {
    connect(stage)
    try await host.showPicture()
    await eventually { stage.visit.shown?.chrome.hasPicture == true }
  }

  // Studio's picture on the stage, controlled, with its window key; what Studio hears on its input from then on is
  // kept.
  private func controlling(_ stage: StageController, at host: Link) async throws -> Heard {
    try await showPicture(on: stage, from: host)
    stage.pane.input.keyChanged(true, for: stage)
    let heard = Self.listen(host)
    stage.visit.send(.control)
    await eventually { stage.pane.input.controlling }
    return heard
  }

  // What Studio hears on its input, kept as it comes, and when the input ended with the link.
  private struct Heard {
    let messages = Recorder<InputMessage>()
    let ended = Release()

    var all: [InputMessage] {
      messages.all
    }
  }

  // What Studio hears on its input, kept as it comes.
  private static func listen(_ host: Link) -> Heard {
    let heard = Heard()
    // Unstructured: reads until the link closes, then says so.
    Task {
      while let message = try? await host.input.receive() {
        heard.messages.record(message)
      }
      heard.ended.open()
    }
    return heard
  }

  // The let goes Studio heard once every visit left has drained, its last session ended, the stage's clock moved on
  // until they have, and Studio read its input to the link's end. The clock moves only once the `least` let goes
  // expected came: one sent as a visit is paused or left goes while its session lingers, which moving the clock at
  // once would cut short.
  private func letGos(_ heard: Heard, untilDrained stage: StageController, least: Int = 0) async -> Int {
    await eventually { heard.all.filter(\.isLetGo).count >= least }
    await eventually {
      clock.advance(by: .seconds(1))
      return stage.visit.drainingVisits == 0
    }
    await heard.ended.wait()
    return heard.all.filter(\.isLetGo).count
  }

  // What was copied on this device, `text`, and the reads of it so far.
  private final class Board {
    let text: String
    var reads = 0

    init(_ text: String) {
      self.text = text
    }
  }

  private func panelWithCopy() async throws -> (StageController, Board, Recorder<InputMessage>) {
    let (board, pasteboard) = copied("hello")
    let (stage, _) = try await makeStage(pasteboard: pasteboard)
    return (stage, board, controlling(stage, reading: true))
  }

  // A pasteboard holding `text`, which counts its reads.
  private func copied(_ text: String) -> (Board, Pasteboard) {
    let board = Board(text)
    var pasteboard = Pasteboard.empty
    pasteboard.changeCount = { 1 }
    pasteboard.hasText = { true }
    pasteboard.items = { 1 }
    pasteboard.text = {
      board.reads += 1
      return board.text
    }
    return (board, pasteboard)
  }

  // The stage's input controlling Studio, with no visit to run it: what it would send the Mac is kept. Reading, its
  // pastes read this device's clipboard, as a visit's input does.
  private func controlling(_ stage: StageController, reading: Bool = false) -> Recorder<InputMessage> {
    let sent = Recorder<InputMessage>()
    let input = stage.pane.input
    let clipboard = reading ? input.clipboard.reader() : .empty
    input.begin(VisitInput(clipboard: clipboard, send: { sent.record($0) }))
    input.show(.controlling)
    return sent
  }

  // A stage paired with `paired`, whose dials find what `dial` gives, timed on the test's clock, on a device that plays
  // haptics to `heard` where one is given.
  private func makeStage(
    paired: [PairedMac] = [],
    system: SystemLog = SystemLog(),
    signals: DeviceSignals = .cool,
    kind: DeviceKind = .iPad,
    heard: HapticsHeard? = nil,
    pasteboard: Pasteboard = .empty,
    openUpdates: @escaping @MainActor @Sendable () -> Void = {},
    now: @escaping @MainActor @Sendable () -> Date = { MobileSeams.testDate },
    dial: @escaping ViewerSession.Dial = { _, _, _, _, _ throws(LinkError) in throw .closed }
  ) async throws -> (StageController, MobilePreferences) {
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    let preferences = MobilePreferences(choices, kind: .iPad)
    let stage = StageController(
      device: ThisDevice(identity: identity, store: store),
      kind: kind,
      preferences: preferences,
      seams: .test(
        system: system.system,
        clock: clock,
        now: now,
        dial: dial,
        signals: signals,
        playsHaptics: heard != nil,
        haptics: heard?.player ?? .none,
        openUpdates: openUpdates,
        pasteboard: pasteboard
      )
    )
    return (stage, preferences)
  }
}
