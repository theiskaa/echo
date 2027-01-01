import AppKit
import CoreVideo
import EchoFront
import EchoFrontTestSupport
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoHost
@testable import EchoLink
@testable import EchoMac
@testable import EchoUI

/// How the Mac's pane places each generation of the other Mac's picture: the size its drawables are, the stills that
/// stand for the picture before, the waits for its first picture, and what shows before the window is left out of the
/// picture this Mac shares.
@MainActor
@Suite(.timeLimit(.minutes(1)))
final class PicturePlacingTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let clock = ManualClock()
  private let display = DisplayInfo.retina(id: 1, name: "Built-in Retina Display", width: 1512, height: 982)
  private let other = DisplayInfo.retina(id: 2, name: "Studio Display", width: 2560, height: 1440)
  // Its wait for the window to be left out runs on a clock nobody moves, never the real one.
  private let hidden = HiddenWindows(pause: ManualClock.never)
  private let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
  // What the pane told: the viewports asked, and each time no picture drew.
  private var told: [Viewport] = []
  private var noPictures = 0

  isolated deinit {
    pasteboard.releaseGlobally()
  }

  // A pane showing `display` at Fit, its window not yet left out of the picture this Mac shares.
  private func pane(in window: NSWindow? = nil) -> (PicturePane, leaveOut: () -> Void) {
    let window = window ?? self.window
    let running = hidden.watch {}
    hidden.left(out: [], by: running)
    var events = PaneEvents.none
    events.resized = { [weak self] in self?.told.append($0) }
    events.noPicture = { [weak self] in self?.noPictures += 1 }
    var shown = PaneWindow.none
    shown.window = { window }
    let pane = PicturePane(
      preferences: Preferences(PreferenceStore.inMemory()),
      leftOut: hidden,
      events: events,
      window: shown,
      clock: clock,
      reduceMotion: { true },
      catchesKeys: { false },
      heldFlags: { _ in [] }
    )
    pane.frame = NSRect(x: 0, y: 0, width: 1084, height: 664)
    pane.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { _ in })
    pane.show(display: display)
    pane.layoutSubtreeIfNeeded()
    let number = UInt32(window.windowNumber)
    return (pane, { [hidden] in hidden.left(out: [number], by: running) })
  }

  // A part of the display.
  private static func part(_ x: UInt16) throws -> Region {
    try #require(Region(x: x, y: 1000, width: 20000, height: 20000))
  }

  // A generation of `display` showing `region`, at a size no view here has.
  private func generation(_ number: UInt32, region: Region? = nil) -> StreamStarted {
    StreamStarted(generation: number, display: display.id, width: 1920, height: 1246, region: region)
  }

  // Lets the first picture's wait run out once.
  private func waitOut() async {
    await clock.until(asleep: Motion.firstPictureWait)
    clock.advance(by: Motion.firstPictureWait)
  }

  @Test("a generation of all of the display is drawn at its own pixels, so its pictures pass a gate that checks them")
  func wholeGenerationPassesGate() async throws {
    let (pane, _) = pane()
    defer { pane.end() }
    let started = generation(1)
    #expect(await pane.started(started))
    #expect(pane.metalLayer.drawableSize == CGSize(width: 1920, height: 1246))
    let renderer = try #require(await PictureRenderer(layer: pane.metalLayer))
    let gate = PictureGate(byGeneration: true)
    gate.letThrough(started.generation, size: PictureSize(width: 1920, height: 1246))
    let picture = try #require(CVPixelBuffer.small())
    let sink = gate.sink(renderer)
    #expect(sink.draw(picture, PictureTag(generation: 1, frame: 1, qp: 22)) { _, _ in })
  }

  @Test("a generation of another display isn't placed, and each one placed hides the layer until its first picture")
  func placesGenerations() async throws {
    let (pane, _) = pane()
    defer { pane.end() }
    let elsewhere = StreamStarted(generation: 1, display: other.id, width: 100, height: 100)
    #expect(!(await pane.started(elsewhere)))
    #expect(await pane.started(generation(2)))
    #expect(pane.picture.placed?.region == nil)
    #expect(pane.placing.stills.hidesLayer)
    try pane.drawSample(2)
    await eventually { !pane.placing.stills.hidesLayer }
    let region = try Self.part(1000)
    #expect(await pane.started(generation(3, region: region)))
    #expect(pane.picture.placed?.region == region)
    #expect(pane.metalLayer.drawableSize == CGSize(width: 1920, height: 1246))
    #expect(pane.placing.stills.hidesLayer)
  }

  @Test("a zoom asks for all of the display first, its part over that, and so again once a message stood in its place")
  func wholeFirst() async throws {
    let (pane, leaveOut) = pane()
    defer { pane.end() }
    leaveOut()
    pane.picture.setScale = 1
    pane.show(scale: .actual)
    #expect(told.allSatisfy { $0.region == nil })
    for number in [UInt32(1), 3] {
      #expect(await pane.started(generation(number)))
      try pane.drawSample(number)
      pane.answered()
      #expect(told.last?.region != nil)
      #expect(await pane.started(generation(number + 1, region: told.last?.region)))
      #expect(pane.placing.stills.cover.showsWhole)
      var locked = PreviewStates.controlling
      locked.hasPicture = false
      locked.message = PreviewStates.cantReach
      pane.apply(locked)
      #expect(!pane.placing.stills.cover.showsWhole)
      pane.apply(PreviewStates.controlling)
      #expect(told.last?.region == nil)
    }
  }

  @Test("at a new size a picture of all of the display goes on counting, and one under a part is asked for afresh")
  func newSize() async throws {
    let (pane, leaveOut) = pane()
    defer { pane.end() }
    leaveOut()
    pane.picture.setScale = 1
    #expect(await pane.started(generation(1)))
    try pane.drawSample(1)
    pane.answered()
    pane.show(display: .retina(id: display.id, name: display.name, width: 1280, height: 831))
    pane.show(scale: .actual)
    #expect(told.last?.region != nil)
    #expect(await pane.started(generation(2, region: told.last?.region)))
    try pane.drawSample(2)
    #expect(pane.placing.stills.cover.showsWhole)
    pane.show(display: display)
    #expect(told.last?.region == nil)
    #expect(!pane.placing.stills.cover.showsWhole)
  }

  @Test("a first picture that never comes is asked for a few times, then the visit hears none drew, the layer hidden")
  func noPictureAfterTries() async throws {
    let (pane, leaveOut) = pane()
    defer { pane.end() }
    leaveOut()
    await eventually { pane.placing.isLeftOut }
    #expect(await pane.started(generation(3, region: try Self.part(1000))))
    let asked = told.count
    for _ in 0..<PictureWaits.tries {
      await waitOut()
    }
    await eventually { told.count >= asked + PictureWaits.tries }
    await waitOut()
    await eventually { noPictures == 1 }
    #expect(pane.placing.stills.hidesLayer)
    #expect(pane.metalLayer.opacity == .zero)
  }

  @Test("a generation placed before the one awaited drew waits for its own pictures, no longer the one before's")
  func interruptedWholeWait() async throws {
    let (pane, _) = pane()
    defer { pane.end() }
    #expect(await pane.started(generation(2)))
    #expect(await pane.started(generation(3)))
    try pane.drawSample(3)
    await eventually { !pane.placing.stills.hidesLayer }
    #expect(!pane.placing.drawn.awaitsFirst(of: 2))
    #expect(noPictures == 0)
  }

  @Test("while what the other Mac is told is held, a wait for the first picture spends no try and asks nothing")
  func heldRetries() async throws {
    let (pane, _) = pane()
    defer { pane.end() }
    #expect(await pane.started(generation(3, region: try Self.part(1000))))
    pane.holdReports(.resizing)
    let asked = told.count
    for _ in 0...PictureWaits.tries {
      await waitOut()
    }
    await clock.until(asleep: Motion.firstPictureWait)
    #expect(told.count == asked)
    #expect(noPictures == 0)
    pane.releaseReports(.resizing)
    let released = told.count
    await waitOut()
    await eventually { told.count == released + 1 }
    #expect(noPictures == 0)
  }

  @Test("while a pinch moves the zoom, a wait for the first picture spends no try, as the viewport waits to be told")
  func pinchHoldsRetries() async throws {
    let (pane, _) = pane()
    defer { pane.end() }
    #expect(await pane.started(generation(3, region: try Self.part(1000))))
    pane.beginPinch(at: CGPoint(x: 400, y: 300), time: 0)
    pane.movePinch(1, time: 1)
    for _ in 0...PictureWaits.tries {
      await waitOut()
    }
    await clock.until(asleep: Motion.firstPictureWait)
    #expect(noPictures == 0)
  }

  @Test("while the window can't be seen, a wait for the first picture spends no try and asks nothing")
  func unseenHoldsRetries() async throws {
    let (pane, _) = pane()
    defer { pane.end() }
    #expect(await pane.started(generation(3, region: try Self.part(1000))))
    pane.see(false)
    let asked = told.count
    for _ in 0...PictureWaits.tries {
      await waitOut()
    }
    await clock.until(asleep: Motion.firstPictureWait)
    #expect(told.count == asked)
    #expect(noPictures == 0)
  }

  @Test("neither still nor the layer shows before the window is left out, though both stills hold a picture")
  func stillsWaitForLeftOut() async throws {
    let (pane, leaveOut) = pane()
    defer { pane.end() }
    #expect(await pane.started(generation(1)))
    try pane.drawSample(1)
    await eventually { !pane.placing.stills.hidesLayer }
    #expect(await pane.started(generation(2, region: try Self.part(1000))))
    try pane.drawSample(2)
    await eventually { !pane.placing.stills.hidesLayer }
    #expect(await pane.started(generation(3, region: try Self.part(30000))))
    #expect(pane.placing.stills.cover.whole != nil)
    #expect(pane.placing.stills.cover.before != nil)
    #expect(!pane.placing.stills.shows)
    #expect(pane.metalLayer.opacity == .zero)
    leaveOut()
    await eventually { pane.placing.isLeftOut }
    #expect(pane.placing.stills.shows)
    #expect(pane.metalLayer.opacity == .zero)
  }

  @Test(
    "while a viewer controls this Mac, another Mac's picture is covered until this Mac's own person is at its window"
  )
  func coveredFromViewer() async throws {
    let window = KeyWindow()
    let (pane, _) = pane(in: window)
    defer { pane.end() }
    let stills = pane.placing.stills
    let person = pane.input.person
    pane.placing.leftOut()
    stills.stand(try PicturePane.sample(), region: nil, qp: 22, over: pane.metalLayer) { _ in .zero }
    #expect(stills.shows)
    person.viewed(by: HostState.usingKey)
    #expect(!stills.shows)
    stills.firstDrawn(in: pane.metalLayer, fades: false)
    #expect(pane.metalLayer.opacity == .zero)
    person.came(try .byPerson(.mouse(.leftMouseDown, at: .zero, in: window)))
    #expect(pane.metalLayer.opacity == 1)
    window.key = false
    pane.route()
    // The turn's end, which the person's leaving waits for.
    await Task {}.value
    #expect(pane.metalLayer.opacity == .zero)
    person.viewed(by: nil)
    #expect(pane.metalLayer.opacity == 1)
  }

  @Test("a picture covered as it fades in shows fully once it is uncovered, though its fade was cut short")
  func coveredMidFade() throws {
    let window = KeyWindow()
    let (pane, _) = pane(in: window)
    defer { pane.end() }
    pane.placing.leftOut()
    pane.placing.stills.stand(nil, region: nil, qp: .zero, over: pane.metalLayer) { _ in .zero }
    pane.placing.stills.firstDrawn(in: pane.metalLayer, fades: true)
    pane.input.person.viewed(by: HostState.usingKey)
    #expect(pane.metalLayer.opacity == .zero)
    pane.input.person.viewed(by: nil)
    #expect(pane.metalLayer.opacity == 1)
  }

  @Test("a picture covered from a viewer says so where it stood, but not to the person who sends it into the Dock")
  func coverSaysWhy() throws {
    let window = KeyWindow()
    let (pane, _) = pane(in: window)
    defer { pane.end() }
    pane.thisMac = { "Studio" }
    pane.apply(PreviewStates.controlling)
    let person = pane.input.person
    person.viewed(by: HostState.usingKey)
    #expect(pane.drawn?.chrome.note == GuardNoteWords.hidden("Studio"))
    person.came(try .byPerson(.mouse(.leftMouseDown, at: .zero, in: window)))
    #expect(pane.drawn?.chrome == PreviewStates.controlling)
    pane.isDrawnByMacOS = true
    #expect(pane.placing.isCovered)
    #expect(pane.drawn?.chrome == PreviewStates.controlling)
  }

  @Test("with no picture to cover, a visit says nothing of one, as while it connects")
  func nothingToCover() {
    let (pane, _) = pane(in: KeyWindow())
    defer { pane.end() }
    var connecting = PreviewStates.controlling
    connecting.hasPicture = false
    pane.input.person.viewed(by: HostState.usingKey)
    pane.apply(connecting)
    #expect(pane.placing.isCovered)
    #expect(pane.drawn?.chrome == connecting)
  }

  @Test("another display hides the layer, holding the one before's picture, until the new display's first picture")
  func displaySwitchBlanks() async throws {
    let (pane, leaveOut) = pane()
    defer { pane.end() }
    leaveOut()
    await eventually { pane.placing.isLeftOut }
    #expect(await pane.started(generation(1)))
    try pane.drawSample(1)
    await eventually { pane.metalLayer.opacity == 1 }
    pane.show(display: other)
    #expect(pane.metalLayer.opacity == .zero)
    #expect(pane.placing.stills.hidesLayer)
    #expect(pane.picture.placed == nil)
    let next = StreamStarted(generation: 2, display: other.id, width: 1920, height: 1080)
    #expect(await pane.started(next))
    #expect(pane.metalLayer.opacity == .zero)
    try pane.drawSample(2)
    await eventually { pane.metalLayer.opacity == 1 }
  }

  @Test("a display switched to whose picture never starts is asked for again, then the visit hears none drew")
  func switchAwaitsStart() async {
    let (pane, _) = pane()
    defer { pane.end() }
    pane.show(display: other)
    for _ in 0...PictureWaits.tries {
      await waitOut()
    }
    await eventually { noPictures == 1 }
  }

  @Test("once the other Mac starts another display than the one shown, the one shown is asked for until it starts")
  func startedElsewhere() async {
    let (pane, _) = pane()
    defer { pane.end() }
    let asked = told.count
    #expect(!(await pane.started(StreamStarted(generation: 1, display: other.id, width: 100, height: 100))))
    await waitOut()
    await clock.until(asleep: Motion.firstPictureWait)
    #expect(told.count == asked + 1)
    #expect(told.last?.display == display.id)
    #expect(await pane.started(generation(2)))
    #expect(noPictures == 0)
  }

  @Test("a visit's end lets go of the picture kept, the stills and the wait for a first picture")
  func endClears() async throws {
    let (pane, _) = pane()
    #expect(await pane.started(generation(1)))
    try pane.drawSample(1)
    await eventually { !pane.placing.stills.hidesLayer }
    #expect(await pane.started(generation(2, region: try Self.part(1000))))
    #expect(pane.placing.stills.cover.whole != nil)
    pane.end()
    #expect(pane.placing.drawn.last().image == nil)
    #expect(pane.placing.stills.cover.whole == nil)
    #expect(pane.picture.placed == nil)
    #expect(!pane.placing.drawn.awaitsFirst(of: 2))
  }

  @Test("a new session's first picture of another display shows after a later generation of the session before")
  func newSessionNumbersAfresh() async throws {
    let (pane, leaveOut) = pane()
    defer { pane.end() }
    leaveOut()
    #expect(await pane.started(generation(5)))
    try pane.drawSample(5)
    // A reconnect: the session's gate stands, then its first ask comes.
    VisitSurface.pane(pane).sessionPictures?()
    pane.newSession()
    pane.show(display: other)
    #expect(await pane.started(StreamStarted(generation: 1, display: other.id, width: 1920, height: 1080)))
    try pane.drawSample(1)
    #expect(pane.placing.drawn.last().generation == 1)
    await eventually { pane.metalLayer.opacity == 1 }
  }

  @Test("a session's asks, told twice as its displays come, never number its pictures afresh again")
  func asksKeepSession() {
    let (pane, _) = pane()
    defer { pane.end() }
    let session = pane.placing.drawn.session
    pane.newSession()
    pane.newSession()
    #expect(pane.placing.drawn.session == session)
  }

  @Test("after a reconnect a still stands where its own session's generation showed, not the new one of that number")
  func stillOfSessionBefore() async throws {
    let (pane, _) = pane()
    defer { pane.end() }
    let left = try Self.part(1000)
    #expect(await pane.started(generation(1, region: left)))
    try pane.drawSample(1)
    // A reconnect: the session's gate stands, then its first ask comes.
    VisitSurface.pane(pane).sessionPictures?()
    pane.newSession()
    #expect(await pane.started(generation(1, region: try Self.part(40000))))
    #expect(await pane.started(generation(2, region: try Self.part(20000))))
    #expect(pane.placing.stills.cover.before?.region == left)
  }
}
