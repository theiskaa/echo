import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StagePaneTypingTests {
  private let builtIn = DisplayInfo.retina14
  // An upright phone's room.
  private let room = PictureRoom(whole: CGSize(width: 386, height: 700))
  private let caret = Region(x: 20000, y: 30000, width: 60, height: 1300)

  // A pane controlling Studio's built-in display at Fit, which records each zoom to type it asks a stage for.
  private func pane(clock: ManualClock = ManualClock()) -> (StagePane, Recorder<PictureZoom>) {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.room(room)
    pane.show(display: builtIn)
    pane.input.show(.controlling)
    let asked = Recorder<PictureZoom>()
    pane.stage.zoom = { zoom, _, _ in
      asked.record(zoom)
      return .noStage
    }
    return (pane, asked)
  }

  @Test("the keyboard over a phone's Fit zooms to type about the caret, to show its text as 13-point text at 100%")
  func keyboardZooms() throws {
    let (pane, asked) = pane()
    pane.heard(Focus(window: nil, caret: caret, field: .notText, turn: 0))
    pane.input.typing = true
    let shown = try #require(caret)
    let readable = TypingZoom.lineCaret / (Pointer.share(shown.height) * CGFloat(builtIn.pointHeight))
    #expect(asked.all == [.zoomed(readable)])
    #expect(pane.zoom == .zoomed(readable))
    let middle = try #require(pane.middle)
    #expect(abs(middle.x - (Pointer.share(shown.x) + Pointer.share(shown.width) / 2)) < 0.0001)
  }

  @Test("the keyboard coming or going during a pinch leaves the zoom to the fingers, and what they came to stays")
  func pinchKeepsItsZoom() {
    let (pane, _) = pane()
    let asked = Recorder<PictureZoom>()
    pane.stage.zoom = { zoom, _, _ in
      asked.record(zoom)
      return .held
    }
    pane.input.typing = true
    #expect(asked.all == [.zoomed(1)])
    #expect(pane.zoom == .fit)
    pane.zoomed(to: .zoomed(1.5), middle: StagePane.centre)
    pane.movedByHand(to: 1.5)
    pane.input.keyboardHidden()
    #expect(asked.all == [.zoomed(1)])
    #expect(pane.zoom == .zoomed(1.5))
  }

  @Test("hiding the keyboard goes back to Fit, and focus taking it away keeps the zoom")
  func hideGoesBack() {
    let (byFocus, _) = pane()
    byFocus.input.typing = true
    byFocus.heard(Focus(window: nil, caret: caret, field: .notText, turn: 0))
    byFocus.keyboardWent(byPerson: false)
    byFocus.input.typing = false
    #expect(byFocus.zoom == .zoomed(1))
    let (byPerson, _) = pane()
    byPerson.input.typing = true
    byPerson.input.keyboardHidden()
    #expect(byPerson.zoom == .fit)
  }

  @Test("a visit left while focus had put the keyboard away ends the zoom to type, so the next visit's zooms afresh")
  func leavingEndsTheZoomToType() {
    let (pane, asked) = pane()
    pane.input.typing = true
    pane.keyboardWent(byPerson: false)
    pane.input.typing = false
    pane.end()
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.show(display: builtIn)
    pane.input.show(.controlling)
    pane.input.typing = true
    #expect(asked.all == [.zoomed(1), .zoomed(1)])
    #expect(pane.zoom == .zoomed(1))
  }

  @Test("leaving with the keyboard up keeps the zoom from before it came, though the picture slides away as it stood")
  func leavingKeepsTheZoomBeforeTyping() {
    let (pane, _) = pane()
    let keeps = Recorder<KeptZoom?>()
    pane.events.keepZoom = { _, zoom in keeps.record(zoom) }
    pane.input.typing = true
    #expect(pane.zoom == .zoomed(1))
    pane.slidesAway = true
    pane.end()
    #expect(keeps.all == [nil])
    #expect(pane.zoom == .zoomed(1))
  }

  @Test("another display showing ends the zoom to type, so the one left keeps its own zoom and the new one stays put")
  func displaySwitchEndsTheZoomToType() {
    let (pane, _) = pane()
    let keeps = Recorder<KeptZoom?>()
    pane.events.keepZoom = { _, zoom in keeps.record(zoom) }
    pane.events.keptZoom = { $0 == 2 ? KeptZoom(zoom: 1.5, middle: StagePane.centre) : nil }
    pane.input.typing = true
    #expect(pane.zoom == .zoomed(1))
    var second = builtIn
    second.id = 2
    pane.show(display: second)
    #expect(keeps.all == [nil])
    pane.input.keyboardHidden()
    #expect(pane.zoom == .zoomed(1.5))
  }

  @Test("a caret heard at a zoom is followed while typing, and not after the person pans, until they type")
  func followsTheCaret() throws {
    let clock = ManualClock()
    let (pane, _) = pane(clock: clock)
    let followed = Recorder<CGRect>()
    pane.stage.followCaret = { followed.record($0) }
    let carets: [UInt16] = [20000, 20100, 20200]
    let moving = carets.map { x in
      Focus(window: nil, caret: Region(x: x, y: 30000, width: 60, height: 1300), field: .text)
    }
    pane.input.typing = true
    pane.heard(moving[0])
    pane.movedByHand(to: nil)
    pane.heard(moving[1])
    #expect(followed.all.count == 1)
    // The app moved that caret by itself, so it stands still a while before it is followed again.
    clock.advance(by: CaretFollow.calm)
    pane.input.send(.text(try #require(TypedText("a"))))
    pane.heard(moving[2])
    #expect(followed.all.map(\.minX) == [carets[0], carets[2]].map { CGFloat(Pointer.share($0)) })
  }

  @Test("with the keyboard up and nothing typed for a moment, a terminal moving its caret as it redraws moves nothing")
  func redrawMovesNothing() {
    let clock = ManualClock()
    let (pane, _) = pane(clock: clock)
    let followed = Recorder<CGRect>()
    pane.stage.followCaret = { followed.record($0) }
    pane.input.typing = true
    let far = Region(x: 100, y: 100, width: 60, height: 1300)
    pane.heard(Focus(window: nil, caret: caret, field: .text))
    #expect(followed.all.count == 1)
    for _ in 0..<20 {
      clock.advance(by: .milliseconds(500))
      pane.heard(Focus(window: nil, caret: far, field: .text))
      pane.heard(Focus(window: nil, caret: caret, field: .text))
    }
    #expect(followed.all.count == 1)
  }

  @Test("the room changing long after the last key keeps the caret in sight, but not one the app moves by itself")
  func roomChangeLooks() {
    let clock = ManualClock()
    let (pane, _) = pane(clock: clock)
    let followed = Recorder<CGRect>()
    pane.input.typing = true
    pane.heard(Focus(window: nil, caret: caret, field: .text))
    clock.advance(by: .seconds(60))
    pane.stage.followCaret = { followed.record($0) }
    pane.roomChangedAtCaret()
    #expect(followed.all.count == 1)
    pane.heard(Focus(window: nil, caret: Region(x: 100, y: 100, width: 60, height: 1300), field: .text))
    pane.roomChangedAtCaret()
    #expect(followed.all.count == 1)
  }

  @Test("a pause control comes back from leaves the keyboard over the picture, and the caret followed no longer for it")
  func pauseKeepsTheKeyboard() {
    let clock = ManualClock()
    let (pane, _) = pane(clock: clock)
    pane.input.typing = true
    clock.advance(by: .seconds(60))
    pane.input.draw(.studio(.controlling) { .reconnecting($0) })
    #expect(pane.keyboardUp)
    pane.input.show(.controlling)
    #expect(pane.keyboardUp)
    #expect(!pane.caretFollow.follows(at: pane.input.elapsed()))
  }

  @Test("Watch taken while the picture is paused puts the keyboard away, and a line waiting says it may go elsewhere")
  func watchTakenInAPause() {
    let (pane, _) = pane()
    pane.input.typing = true
    pane.input.draft("hello")
    pane.input.dictating(true)
    pane.input.draw(.studio(.controlling) { .reconnecting($0) })
    #expect(!pane.input.words.hold.moved)
    pane.input.draw(.studio(.watching) { .reconnecting($0) })
    #expect(!pane.input.typing)
    #expect(!pane.keyboardUp)
    #expect(pane.input.words.hold.moved)
    pane.input.type(" there")
    #expect(pane.input.typed.waiting == "hello")
  }

  @Test("the view moved by hand pauses the caret on that display and visit alone")
  func pauseEndsWithTheDisplay() {
    let (pane, _) = pane()
    pane.movedByHand(to: nil)
    var second = builtIn
    second.id = 2
    pane.show(display: second)
    #expect(!pane.caretFollow.paused)
    pane.movedByHand(to: nil)
    pane.end()
    #expect(!pane.caretFollow.paused)
  }

  @Test("the view pinched before the keyboard comes up stays put as the caret moves, until a key is typed")
  func keyboardKeepsThePause() throws {
    let (pane, _) = pane()
    let followed = Recorder<CGRect>()
    pane.stage.followCaret = { followed.record($0) }
    pane.zoomed(to: .zoomed(3), middle: StagePane.centre)
    pane.movedByHand(to: 3)
    pane.input.typing = true
    pane.caretHeard(caret)
    #expect(followed.all.isEmpty)
    pane.input.send(.text(try #require(TypedText("a"))))
    pane.caretHeard(caret)
    #expect(followed.all.count == 1)
  }

  @Test("an app that tells no caret is never followed")
  func noCaretNoFollow() {
    let (pane, _) = pane()
    let followed = Recorder<CGRect>()
    pane.stage.followCaret = { followed.record($0) }
    pane.input.typing = true
    pane.heard(Focus(window: nil, caret: nil, field: .text, turn: 0))
    #expect(followed.all.isEmpty)
  }

  @Test(
    "an app that tells no caret has a field about the place clicked followed from a key typed soon after, until focus moves"
  )
  func clickFollowedWithoutCaret() throws {
    let clock = ManualClock()
    let (pane, _) = pane(clock: clock)
    let followed = Recorder<CGRect>()
    pane.stage.followCaret = { followed.record($0) }
    pane.input.typing = true
    pane.heard(Focus(window: nil, caret: nil, field: .unknown, turn: 0))
    let picture = CGSize(width: 1512, height: 982)
    let at = CGPoint(x: 756, y: 900)
    pane.input.press(Click.primary, at: at, in: picture, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
    pane.input.release(Click.primary, at: at, in: picture)
    #expect(followed.all.isEmpty)
    clock.advance(by: .seconds(2))
    pane.input.send(.text(try #require(TypedText("a"))))
    let field = try #require(followed.all.last)
    #expect(abs(field.midX - 0.5) < 0.0001)
    #expect(abs(field.midY - at.y / picture.height) < 0.0001)
    #expect(abs(field.width - ClickAim.field.width / picture.width) < 0.0001)
    pane.heard(Focus(window: nil, caret: nil, field: .unknown, turn: 1))
    pane.input.send(.text(try #require(TypedText("c"))))
    #expect(followed.all.count == 1)
    pane.input.press(Click.primary, at: .zero, in: picture, time: .seconds(3), by: .keyOrClick, reach: 4)
    pane.input.release(Click.primary, at: .zero, in: picture)
    clock.advance(by: .seconds(20))
    pane.input.send(.text(try #require(TypedText("b"))))
    #expect(followed.all.count == 1)
  }

  @Test("the keyboard brought soon after a click, in an app that tells no caret, zooms to type about the place clicked")
  func keyboardZoomsAboutTheClick() throws {
    let (pane, _) = pane()
    pane.heard(Focus(window: nil, caret: nil, field: .unknown, turn: 0))
    let picture = CGSize(width: 1512, height: 982)
    let at = CGPoint(x: 1134, y: 245)
    pane.input.press(Click.primary, at: at, in: picture, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
    pane.input.release(Click.primary, at: at, in: picture)
    pane.input.typing = true
    let middle = try #require(pane.middle)
    #expect(abs(middle.x - at.x / picture.width) < 0.0001)
    #expect(abs(middle.y - at.y / picture.height) < 0.0001)
  }

  @Test("a primary click is the last click; a secondary one, or one while watching, isn't; a new display forgets it")
  func lastClick() {
    let (pane, _) = pane()
    let picture = CGSize(width: 1512, height: 982)
    let at = CGPoint(x: 756, y: 491)
    pane.input.press(Click.primary, at: at, in: picture, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
    pane.input.release(Click.primary, at: at, in: picture)
    #expect(pane.input.lastClick == CGPoint(x: 0.5, y: 0.5))
    let corner = CGPoint(x: 1512, y: 982)
    pane.input.press(Click.secondary, at: corner, in: picture, time: .seconds(1), by: .keyOrClick, reach: 4)
    pane.input.release(Click.secondary, at: corner, in: picture)
    #expect(pane.input.lastClick == CGPoint(x: 0.5, y: 0.5))
    pane.mapAsked = true
    let other = DisplayInfo.screen(2, width: 100, height: 100, scale: 1)
    pane.show(display: other)
    #expect(pane.input.lastClick == nil)
    #expect(!pane.mapAsked)
    pane.input.show(.watching)
    pane.input.press(Click.primary, at: at, in: picture, time: .seconds(2), by: .keyOrClick, reach: 4)
    #expect(pane.input.lastClick == nil)
  }

  @Test("a new session and the visit's end forget the last click")
  func lastClickForgotten() {
    let (pane, _) = pane()
    pane.input.lastClick = CGPoint(x: 0.2, y: 0.2)
    pane.newSession()
    #expect(pane.input.lastClick == nil)
    pane.input.lastClick = CGPoint(x: 0.2, y: 0.2)
    pane.mapAsked = true
    pane.end()
    #expect(pane.input.lastClick == nil)
    #expect(!pane.mapAsked)
  }
}
