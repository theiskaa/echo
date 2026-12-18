import AppKit
import EchoFront
import EchoFrontTestSupport
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoApp
@testable import EchoHost
@testable import EchoLink
@testable import EchoUI

@MainActor
final class PicturePaneTypingTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let clock = ManualClock()
  private let window = KeyWindow()
  // A 5K display: at Fit in the pane its 13-point text shows at about 5 points.
  let display = DisplayInfo(
    id: 1,
    name: "Studio Display",
    pixelWidth: 5120,
    pixelHeight: 2880,
    pointWidth: 2560,
    pointHeight: 1440
  )
  private let other = DisplayInfo(
    id: 2,
    name: "Built-in Retina Display",
    pixelWidth: 3024,
    pixelHeight: 1964,
    pointWidth: 1512,
    pointHeight: 982
  )
  // What the pane asked the visit for, Fit or 100%, what it kept for the next picture, and whether it wanted focus, in
  // turn; and whether the visit refuses a change of scale, as while it reconnects.
  var scales: [ViewerScale] = []
  private var kept: [ViewerScale] = []
  private var focusWanted: [Bool] = []
  private var refusing = false

  isolated deinit {
    pasteboard.releaseGlobally()
  }

  // A pane in a window that says it is key, whose visit takes Fit or 100% as the window's controls do, showing it on
  // the pane at once unless it refuses. Its keys are never caught from this Mac.
  func pane(reduceMotion: Bool = true) -> PicturePane {
    var events = PaneEvents.none
    weak var made: PicturePane?
    events.event = { [weak self] event in
      guard let self, case .scale(let scale) = event else {
        return
      }
      scales.append(scale)
      if !refusing {
        made?.show(scale: scale)
      }
    }
    events.keepScale = { [weak self] in self?.kept.append($0) }
    let pane = PicturePane(
      preferences: Preferences(PreferenceStore.inMemory()),
      leftOut: HiddenWindows(),
      events: events,
      window: PaneWindow(
        window: { [window] in window },
        cardMoved: {},
        reshaped: { _ in },
        ended: {},
        controlChanged: {}
      ),
      clock: clock,
      reduceMotion: { reduceMotion },
      catchesKeys: { false },
      heldFlags: { [] }
    )
    made = pane
    pane.frame = NSRect(x: 0, y: 0, width: 1084, height: 664)
    pane.focusWanted = { [weak self] in self?.focusWanted.append($0) }
    pane.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { _ in })
    pane.show(display: display)
    return pane
  }

  var controlling: ViewerChromeState {
    PreviewStates.controlling
  }

  var watching: ViewerChromeState {
    var chrome = PreviewStates.controlling
    chrome.mode = .watching
    return chrome
  }

  // The picture paused while the person controlled: control comes back with it, Control still chosen.
  private var paused: ViewerChromeState {
    var chrome = watching
    chrome.controlReturns = true
    chrome.dimmed = true
    return chrome
  }

  // A field whose caret stands at a place, `height` tall, all as shares of the display.
  func field(at x: Double, _ y: Double, height: Double = 0.02, turn: UInt8 = 0) throws -> Focus {
    let caret = try #require(
      Region(x: Pointer.position(x), y: Pointer.position(y), width: 20, height: Pointer.position(height))
    )
    return Focus(window: nil, caret: caret, field: .text, turn: turn)
  }

  func box(_ focus: Focus) throws -> CGRect {
    let caret = try #require(focus.caret)
    return CGRect(
      x: Pointer.share(caret.x),
      y: Pointer.share(caret.y),
      width: Pointer.share(caret.width),
      height: Pointer.share(caret.height)
    )
  }

  // The pane controlling at Fit with Zoom to Type on, zoomed to type by a key.
  private func zoomedToType() -> PicturePane {
    let pane = pane()
    pane.zoomsToType = true
    pane.apply(controlling)
    pane.input.typed()
    return pane
  }

  @Test("typing at 100% while controlling moves what shows to keep the caret in sight, at once with Reduce Motion")
  func keepsTheCaret() throws {
    let pane = pane()
    defer { pane.end() }
    pane.apply(controlling)
    pane.show(scale: .actual)
    let before = pane.scroller.contentView.bounds
    let far = try field(at: 0.9, 0.9)
    let expected = try #require(
      CaretClip.origin(keeping: try box(far), shown: before, picture: pane.picture.frame.size)
    )
    pane.input.typed()
    pane.heard(far)
    #expect(pane.scroller.contentView.bounds.origin == expected)
  }

  @Test("without Reduce Motion the view sets off on the follow spring towards the caret")
  func springs() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.apply(controlling)
    pane.show(scale: .actual)
    pane.input.typed()
    pane.heard(try field(at: 0.9, 0.9))
    #expect(pane.caretScroll.target != nil)
  }

  @Test("a caret heard while another display is on its way, before the other Mac started it, never moves the view")
  func fenced() throws {
    let pane = pane()
    defer { pane.end() }
    var places = false
    pane.placesInput = { places }
    pane.startedAsked = { false }
    pane.apply(controlling)
    pane.show(scale: .actual)
    let before = pane.scroller.contentView.bounds.origin
    pane.input.typed()
    pane.heard(try field(at: 0.9, 0.9))
    places = true
    pane.apply(controlling)
    #expect(pane.scroller.contentView.bounds.origin == before)
  }

  @Test("a caret heard once the other Mac started the display asked for is kept until its picture draws")
  func keptUntilDrawn() throws {
    let pane = pane()
    defer { pane.end() }
    var places = false
    pane.placesInput = { places }
    pane.startedAsked = { true }
    pane.apply(controlling)
    pane.show(scale: .actual)
    let before = pane.scroller.contentView.bounds
    let far = try field(at: 0.9, 0.9)
    pane.input.typed()
    pane.heard(far)
    #expect(pane.scroller.contentView.bounds.origin == before.origin)
    places = true
    pane.apply(controlling)
    let expected = try #require(
      CaretClip.origin(keeping: try box(far), shown: before, picture: pane.picture.frame.size)
    )
    #expect(pane.scroller.contentView.bounds.origin == expected)
  }

  @Test("focus is wanted only while input goes to the other Mac at 100%, and none heard meanwhile counts")
  func focusFollowsInput() throws {
    let pane = pane()
    defer { pane.end() }
    pane.apply(controlling)
    #expect(focusWanted.isEmpty)
    pane.show(scale: .actual)
    #expect(focusWanted == [true])
    window.key = false
    pane.route()
    #expect(focusWanted == [true, false])
    pane.heard(try field(at: 0.9, 0.9))
    #expect(pane.typing.caret == nil)
    window.key = true
    pane.route()
    #expect(focusWanted == [true, false, true])
    pane.cover(true)
    #expect(focusWanted == [true, false, true, false])
    pane.cover(false)
    window.onSpace = false
    pane.route()
    #expect(focusWanted == [true, false, true, false, true, false])
    window.onSpace = true
    pane.route()
    pane.show(scale: .fit)
    pane.zoomsToType = true
    pane.end()
    #expect(focusWanted == [true, false, true, false, true, false, true, false, true, false])
  }

  @Test("input stopping for a moment, as the window stops being key, keeps a zoom to type; giving control back ends it")
  func awayKeepsTheZoom() async {
    let pane = zoomedToType()
    defer { pane.end() }
    #expect(scales == [.actual])
    window.key = false
    pane.route()
    await settle()
    #expect(pane.scale == .actual)
    window.key = true
    pane.route()
    pane.apply(watching)
    await eventually { pane.scale == .fit }
    #expect(scales == [.actual, .fit])
  }

  @Test("with Zoom to Type on, the first key at Fit asks for 100% about the caret, and giving control back for Fit")
  func zoomsToType() async throws {
    let pane = pane()
    defer { pane.end() }
    pane.zoomsToType = true
    pane.apply(controlling)
    pane.heard(try field(at: 0.9, 0.9))
    pane.input.typed()
    #expect(scales == [.actual])
    #expect(pane.scale == .actual)
    // The caret's place stands in the middle of what shows, kept on the picture: here its bottom right corner.
    let shown = pane.scroller.contentView.bounds
    let picture = pane.picture.frame.size
    #expect(shown.maxX == picture.width)
    #expect(shown.minY == 0)
    pane.input.typed()
    #expect(scales == [.actual])
    pane.apply(watching)
    await eventually { self.scales == [.actual, .fit] }
    #expect(pane.scale == .fit)
  }

  @Test("a key at Fit zooms to show the caret's text as large as the other Mac's 13-point text shows at 100%")
  func zoomsByTheCaret() throws {
    let pane = pane()
    defer { pane.end() }
    pane.zoomsToType = true
    pane.apply(controlling)
    let small = try field(at: 0.5, 0.5, height: 12 / Double(display.pointHeight))
    pane.heard(small)
    pane.input.typed()
    let caret = try box(small).height * CGFloat(display.pointHeight)
    #expect(scales == [.actual])
    #expect(pane.zooms.zoom == .zoomed(TypingZoom.lineCaret / caret))
  }

  @Test("a zoom to type springs to 100% about the caret and back to Fit as control goes, neither the person's choice")
  func zoomToTypeSprings() async throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    #expect(await pane.started(StreamStarted(generation: 1, display: display.id, width: 1280, height: 720)))
    pane.zoomsToType = true
    pane.apply(controlling)
    pane.heard(try field(at: 0.9, 0.9))
    pane.input.typed()
    #expect(scales == [.actual])
    guard case .settling(_, _, _, .typing) = pane.zooms.phase else {
      Issue.record("no settle to 100%")
      return
    }
    #expect(pane.scale == .fit)
    pane.stepSettle(at: 10, after: .zero)
    #expect(pane.scale == .actual)
    // The caret's place stands in the middle of what shows, kept on the picture: here its bottom right corner.
    let shown = pane.scroller.contentView.bounds
    #expect(abs(shown.maxX - pane.picture.frame.width) < 1)
    #expect(abs(shown.minY) < 1)
    pane.apply(watching)
    await pane.fitting?.value
    #expect(scales == [.actual, .fit])
    guard case .settling(_, _, _, .typing) = pane.zooms.phase else {
      Issue.record("no settle to Fit")
      return
    }
    pane.stepSettle(at: 20, after: 10)
    #expect(pane.scale == .fit)
  }

  @Test("with Zoom to Type off, typing at Fit keeps Fit")
  func zoomOff() throws {
    let pane = pane()
    defer { pane.end() }
    pane.apply(controlling)
    pane.heard(try field(at: 0.9, 0.9))
    pane.input.typed()
    #expect(scales.isEmpty)
    #expect(pane.scale == .fit)
  }

  @Test("a paused picture keeps a zoom to type while control comes back with it, and Watch then ends it")
  func pauseKeepsTheZoom() async {
    let pane = zoomedToType()
    defer { pane.end() }
    pane.apply(paused)
    await settle()
    #expect(scales == [.actual])
    pane.apply(controlling)
    pane.apply(watching)
    await eventually { self.scales == [.actual, .fit] }
  }

  @Test("Fit refused while the visit reconnects waits, and comes once the picture is back")
  func fitWaits() async {
    let pane = zoomedToType()
    defer { pane.end() }
    refusing = true
    pane.apply(watching)
    await eventually { self.scales == [.actual, .fit] }
    #expect(pane.scale == .actual)
    pane.apply(paused)
    await settle()
    #expect(scales == [.actual, .fit])
    refusing = false
    pane.apply(watching)
    await eventually { pane.scale == .fit }
  }

  @Test("a choice made before the return to Fit's turn comes stands")
  func laterChoiceStands() async {
    let pane = zoomedToType()
    defer { pane.end() }
    pane.apply(watching)
    pane.show(scale: .fit)
    pane.show(scale: .actual)
    await settle()
    #expect(scales == [.actual])
    #expect(pane.scale == .actual)
  }

  @Test("Fit chosen while zoomed to type ends it there, and turning Zoom to Type off comes back from one that holds")
  func endsAtFit() async throws {
    let pane = pane()
    defer { pane.end() }
    pane.zoomsToType = true
    pane.apply(controlling)
    pane.input.typed()
    pane.show(scale: .fit)
    pane.apply(watching)
    pane.apply(controlling)
    pane.input.typed()
    #expect(scales == [.actual, .actual])
    pane.zoomsToType = false
    await eventually { self.scales == [.actual, .actual, .fit] }
  }

  @Test("another display shown forgets the caret of the one before, and a zoom to type comes back to Fit for it")
  func otherDisplay() throws {
    let pane = zoomedToType()
    defer { pane.end() }
    pane.heard(try field(at: 0.9, 0.9))
    #expect(pane.typing.caret != nil)
    pane.show(display: other)
    #expect(pane.typing.caret == nil)
    #expect(pane.scale == .fit)
    #expect(kept == [.fit])
  }

  @Test("the first caret on another display is a new place, never one along the line kept in sight on the one before")
  func otherDisplayNewPlace() throws {
    let pane = pane()
    defer { pane.end() }
    pane.apply(controlling)
    pane.show(scale: .actual)
    let far = try field(at: 0.9, 0.9)
    pane.input.typed()
    pane.heard(far)
    pane.show(display: other)
    pane.show(scale: .actual)
    let before = pane.scroller.contentView.bounds
    let expected = try #require(
      CaretClip.origin(keeping: try box(far), shown: before, picture: pane.picture.frame.size)
    )
    pane.input.typed()
    pane.heard(far)
    #expect(pane.scroller.contentView.bounds.origin == expected)
  }

  @Test("100% the person chose stays with its display: another opens at its own zoom, and it comes back at 100%")
  func chosenActualStays() {
    let pane = pane()
    defer { pane.end() }
    var zooms: [UInt32: KeptZoom] = [:]
    pane.keptZoom = { zooms[$0] }
    pane.keepZoom = { zooms[$0] = $1 }
    pane.zoomsToType = true
    pane.apply(controlling)
    pane.show(scale: .actual)
    pane.input.typed()
    pane.show(display: other)
    #expect(pane.scale == .fit)
    pane.show(display: display)
    #expect(pane.scale == .actual)
    #expect(kept.isEmpty)
  }

  @Test("the picture going ends a zoom to type, so the visit opened again shows Fit")
  func endKeepsFit() {
    let pane = zoomedToType()
    pane.end()
    #expect(kept == [.fit])
  }

  @Test("scrolling the other Mac stops the view moving and pauses following until a key")
  func wheelPauses() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.apply(controlling)
    pane.show(scale: .actual)
    pane.input.typed()
    pane.heard(try field(at: 0.9, 0.9))
    #expect(pane.caretScroll.target != nil)
    let wheel = try #require(
      CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: -3, wheel2: 0, wheel3: 0)
    )
    pane.picture.scrollWheel(with: try #require(NSEvent(cgEvent: wheel)))
    #expect(pane.caretScroll.target == nil)
    pane.heard(try field(at: 0.1, 0.9))
    #expect(pane.caretScroll.target == nil)
  }

  @Test("a press while another display is on its way is no place to keep in sight")
  func fencedPress() {
    let pane = pane()
    defer { pane.end() }
    var places = false
    pane.placesInput = { places }
    pane.apply(controlling)
    pane.show(scale: .actual)
    let before = pane.scroller.contentView.bounds.origin
    pane.picture.onClick(CGPoint(x: 0.9, y: 0.9))
    places = true
    pane.input.typed()
    #expect(pane.scroller.contentView.bounds.origin == before)
  }

  @Test("a window resized while the view moves sets it towards the caret in the room it has now")
  func resizeRetargets() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.apply(controlling)
    pane.show(scale: .actual)
    let far = try field(at: 0.9, 0.9)
    pane.input.typed()
    pane.heard(far)
    let wide = try #require(pane.caretScroll.target)
    pane.frame = NSRect(x: 0, y: 0, width: 600, height: 400)
    pane.layoutSubtreeIfNeeded()
    let shown = pane.scroller.contentView.bounds
    let caret = try box(far)
    let expected = try #require(
      CaretClip.origin(keeping: caret, after: caret, shown: shown, picture: pane.picture.frame.size)
    )
    #expect(pane.caretScroll.target == expected)
    #expect(expected != wide)
  }

  @Test("the picture sized again for another screen's scale keeps the caret followed in sight")
  func scaleRetargets() throws {
    let pane = pane()
    defer { pane.end() }
    pane.apply(controlling)
    pane.show(scale: .actual)
    let far = try field(at: 0.9, 0.9)
    pane.input.typed()
    pane.heard(far)
    let size = pane.picture.frame.size
    pane.picture.frame.size = CGSize(width: size.width * 2, height: size.height * 2)
    pane.viewDidChangeBackingProperties()
    #expect(pane.picture.frame.size == size)
    let caret = try box(far)
    let shown = pane.scroller.contentView.bounds
    let place = CGPoint(x: caret.midX * size.width, y: (1 - caret.midY) * size.height)
    #expect(shown.contains(place))
  }

  @Test("giving control back stops the view moving, and the caret then moving after control is taken again stays")
  func givingBackStops() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.apply(controlling)
    pane.show(scale: .actual)
    pane.input.typed()
    pane.heard(try field(at: 0.9, 0.9))
    #expect(pane.caretScroll.target != nil)
    pane.apply(watching)
    #expect(pane.caretScroll.target == nil)
    pane.apply(controlling)
    pane.heard(try field(at: 0.1, 0.9))
    #expect(pane.caretScroll.target == nil)
  }
}
