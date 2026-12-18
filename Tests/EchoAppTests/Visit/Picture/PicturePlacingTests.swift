import AppKit
import CoreVideo
import EchoFront
import EchoFrontTestSupport
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoApp
@testable import EchoHost
@testable import EchoLink
@testable import EchoUI

/// How the Mac's pane places each generation of the other Mac's picture: the size its drawables are, the stills that
/// stand for the picture before, the waits for its first picture, and what shows before the window is left out of the
/// picture this Mac shares.
@MainActor
@Suite(.timeLimit(.minutes(1)))
final class PicturePlacingTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let clock = ManualClock()
  private let display = DisplayInfo(
    id: 1,
    name: "Built-in Retina Display",
    pixelWidth: 3024,
    pixelHeight: 1964,
    pointWidth: 1512,
    pointHeight: 982
  )
  private let other = DisplayInfo(
    id: 2,
    name: "Studio Display",
    pixelWidth: 5120,
    pixelHeight: 2880,
    pointWidth: 2560,
    pointHeight: 1440
  )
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
  private func pane() -> (PicturePane, leaveOut: () -> Void) {
    let running = hidden.watch {}
    hidden.left(out: [], by: running)
    var events = PaneEvents.none
    events.resized = { [weak self] in self?.told.append($0) }
    events.noPicture = { [weak self] in self?.noPictures += 1 }
    var shown = PaneWindow.none
    shown.window = { [window] in window }
    let pane = PicturePane(
      preferences: Preferences(PreferenceStore.inMemory()),
      leftOut: hidden,
      events: events,
      window: shown,
      clock: clock,
      reduceMotion: { true },
      catchesKeys: { false },
      heldFlags: { [] }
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

  // A picture of `generation` drawn, as a sample stands one in.
  private static func draw(_ pane: PicturePane, _ generation: UInt32) throws {
    let context = try #require(
      CGContext(
        data: nil,
        width: 8,
        height: 8,
        bitsPerComponent: 8,
        bytesPerRow: .zero,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
      )
    )
    let image = try #require(context.makeImage())
    pane.placing.drawn.drew(image, PictureTag(generation: generation, frame: 1, qp: 22))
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
    let renderer = try #require(PictureRenderer(layer: pane.metalLayer))
    let gate = PictureGate(byGeneration: true)
    gate.letThrough(started.generation, size: PictureSize(width: 1920, height: 1246))
    let picture = try #require(Self.picture())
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
    try Self.draw(pane, 2)
    await eventually { !pane.placing.stills.hidesLayer }
    let region = try Self.part(1000)
    #expect(await pane.started(generation(3, region: region)))
    #expect(pane.picture.placed?.region == region)
    #expect(pane.metalLayer.drawableSize == CGSize(width: 1920, height: 1246))
    #expect(pane.placing.stills.hidesLayer)
  }

  @Test("a first picture that never comes is asked for a few times, then the visit hears none drew, the layer hidden")
  func noPictureAfterTries() async throws {
    let (pane, leaveOut) = pane()
    defer { pane.end() }
    leaveOut()
    await eventually { pane.placing.isLeftOut }
    #expect(await pane.started(generation(3, region: try Self.part(1000))))
    let asked = told.count
    for _ in 0..<PicturePlacing.firstPictureTries {
      await waitOut()
    }
    await eventually { told.count >= asked + PicturePlacing.firstPictureTries }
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
    try Self.draw(pane, 3)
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
    for _ in 0...PicturePlacing.firstPictureTries {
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
    for _ in 0...PicturePlacing.firstPictureTries {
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
    for _ in 0...PicturePlacing.firstPictureTries {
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
    try Self.draw(pane, 1)
    await eventually { !pane.placing.stills.hidesLayer }
    #expect(await pane.started(generation(2, region: try Self.part(1000))))
    try Self.draw(pane, 2)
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

  @Test("another display hides the layer, holding the one before's picture, until the new display's first picture")
  func displaySwitchBlanks() async throws {
    let (pane, leaveOut) = pane()
    defer { pane.end() }
    leaveOut()
    await eventually { pane.placing.isLeftOut }
    #expect(await pane.started(generation(1)))
    try Self.draw(pane, 1)
    await eventually { pane.metalLayer.opacity == 1 }
    pane.show(display: other)
    #expect(pane.metalLayer.opacity == .zero)
    #expect(pane.placing.stills.hidesLayer)
    #expect(pane.picture.placed == nil)
    let next = StreamStarted(generation: 2, display: other.id, width: 1920, height: 1080)
    #expect(await pane.started(next))
    #expect(pane.metalLayer.opacity == .zero)
    try Self.draw(pane, 2)
    await eventually { pane.metalLayer.opacity == 1 }
  }

  @Test("a display switched to whose picture never starts is asked for again, then the visit hears none drew")
  func switchAwaitsStart() async {
    let (pane, _) = pane()
    defer { pane.end() }
    pane.show(display: other)
    for _ in 0...PicturePlacing.firstPictureTries {
      await waitOut()
    }
    await eventually { noPictures == 1 }
  }

  @Test("a visit's end lets go of the picture kept, the stills and the wait for a first picture")
  func endClears() async throws {
    let (pane, _) = pane()
    #expect(await pane.started(generation(1)))
    try Self.draw(pane, 1)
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
    try Self.draw(pane, 5)
    // A reconnect: the session's gate stands, then its first ask comes.
    VisitSurface.pane(pane).sessionPictures?()
    pane.newSession()
    pane.show(display: other)
    #expect(await pane.started(StreamStarted(generation: 1, display: other.id, width: 1920, height: 1080)))
    try Self.draw(pane, 1)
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
    try Self.draw(pane, 1)
    // A reconnect: the session's gate stands, then its first ask comes.
    VisitSurface.pane(pane).sessionPictures?()
    pane.newSession()
    #expect(await pane.started(generation(1, region: try Self.part(40000))))
    #expect(await pane.started(generation(2, region: try Self.part(20000))))
    #expect(pane.placing.stills.cover.before?.region == left)
  }

  // A small 4:4:4 picture, as the decoder hands them over.
  private static func picture() -> CVPixelBuffer? {
    let attributes = [kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary] as CFDictionary
    var buffer: CVPixelBuffer?
    let status = CVPixelBufferCreate(nil, 64, 40, kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange, attributes, &buffer)
    return status == kCVReturnSuccess ? buffer : nil
  }
}
