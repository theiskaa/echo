import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoMobile

/// Input the visit lets land nowhere, as in the moment between a new start and its first picture, leaves nothing on
/// the stage as though the Mac had it: the Mac is told where the pointer is drawn again before the next gesture acts
/// there, and the drawn pointer stays where the Mac's last went.
@MainActor
struct StageInputLandsTests {
  private let picture = CGSize(width: 1000, height: 500)
  private let landed = CGPoint(x: 100, y: 100)

  @Test("in Trackpad mode a pointer put down where it landed nowhere is told again as the next scroll begins")
  func scrollTellsTheMoveAgain() throws {
    let (input, sent, lands) = Self.stage()
    input.touchMode = .trackpad
    scroll(input)
    lands.record(false)
    let hovered = CGPoint(x: 800, y: 400)
    input.pointerPlaced(at: hovered, in: picture)
    lands.record(true)
    let before = sent.all.count
    scroll(input)
    let (x, y) = StagePointer.position(hovered, in: picture)
    let began = Scroll(dx: 0, dy: -1_000, lines: false, phase: .began, momentum: .none)
    let ended = Scroll(dx: 0, dy: 0, lines: false, phase: .ended, momentum: .none)
    let told = InputMessage.pointer(try #require(Pointer(x: x, y: y, buttons: [])))
    #expect(Array(sent.all.dropFirst(before)) == [told, .scroll(began), .scroll(ended)])
  }

  @Test("a tap that landed nowhere leaves the drawn pointer where the Mac's last went, for Trackpad mode")
  func tapNowhereKeepsThePointer() {
    let (input, _, lands) = Self.stage()
    input.tap(Click.primary, at: CGPoint(x: 250, y: 400), in: picture, time: .zero)
    lands.record(false)
    input.tap(Click.primary, at: CGPoint(x: 700, y: 100), in: picture, time: .seconds(10))
    input.touchMode = .trackpad
    let point = input.pointerPoint(in: picture)
    #expect(abs(point.x - 250) < 0.1 && abs(point.y - 400) < 0.1)
  }

  @Test("in Trackpad mode a tap whose press landed nowhere, its release going on, leaves the pointer to be told again")
  func tapNowhereTellsAgain() throws {
    let (input, sent, lands) = Self.stage()
    input.touchMode = .trackpad
    scroll(input)
    lands.record(false)
    let hovered = CGPoint(x: 800, y: 400)
    input.pointerPlaced(at: hovered, in: picture)
    input.tap(Click.primary, at: hovered, in: picture, time: .seconds(10))
    lands.record(true)
    let before = sent.all.count
    scroll(input)
    let (x, y) = StagePointer.position(hovered, in: picture)
    let told = InputMessage.pointer(try #require(Pointer(x: x, y: y, buttons: [])))
    #expect(Array(sent.all.dropFirst(before)).first == told)
  }

  @Test("a tap whose press landed nowhere clicked nothing, so the next tap near it soon after is a single click there")
  func refusedTapCountsInNoRow() throws {
    let (input, sent, lands) = Self.stage()
    lands.record(false)
    #expect(input.tap(Click.primary, at: landed, in: picture, time: .zero) == nil)
    lands.record(true)
    let near = CGPoint(x: landed.x + 15, y: landed.y)
    #expect(input.tap(Click.primary, at: near, in: picture, time: .milliseconds(200)) != nil)
    let (x, y) = StagePointer.position(near, in: picture)
    let downs = sent.all.compactMap { message -> Click? in
      guard case .click(let click) = message, click.down else {
        return nil
      }
      return click
    }
    #expect(downs == [try #require(Click(button: Click.primary, down: true, count: 1, x: x, y: y))])
    input.touchMode = .trackpad
    lands.record(false)
    #expect(input.tap(Click.primary, at: .zero, in: picture, time: .seconds(10)) == nil)
  }

  @Test("a tap at Trackpad mode's pointer is felt as a click only once its press landed")
  func refusedTapIsNotFelt() {
    let heard = HapticsHeard()
    let (input, _, lands) = Self.stage(haptics: heard.player)
    input.touchMode = .trackpad
    lands.record(false)
    input.tap(Click.primary, at: .zero, in: picture, time: .zero)
    #expect(heard.played.isEmpty)
    lands.record(true)
    input.tap(Click.primary, at: .zero, in: picture, time: .seconds(10))
    #expect(heard.played == [.light])
  }

  @Test("a press that landed nowhere holds nothing and keeps no place, and the next is a single click")
  func refusedPress() throws {
    let (input, sent, lands) = Self.stage()
    lands.record(false)
    #expect(input.holdPressed(Click.primary, at: landed, in: picture, time: .zero) == nil)
    #expect(input.lastClick == nil)
    lands.record(true)
    input.move(to: landed, in: picture)
    #expect(!input.release(Click.primary, at: landed, in: picture))
    input.press(Click.primary, at: landed, in: picture, time: .milliseconds(200), by: .touch, reach: 20)
    #expect(input.lastClick != nil)
    let (x, y) = StagePointer.position(landed, in: picture)
    let moved = InputMessage.pointer(try #require(Pointer(x: x, y: y, buttons: [])))
    let down = InputMessage.click(try #require(Click(button: Click.primary, down: true, count: 1, x: x, y: y)))
    #expect(Array(sent.all.suffix(3)) == [moved, moved, down])
  }

  @Test("a scroll whose beginning landed nowhere never coasts after the fingers lift")
  func refusedScrollNeverCoasts() {
    let (input, sent, lands) = Self.stage()
    lands.record(false)
    input.touchScroll(CGPoint(x: 0, y: -10), at: landed, picture: picture, display: picture, phase: .began)
    lands.record(true)
    input.touchScroll(CGPoint(x: 0, y: -10), at: landed, picture: picture, display: picture, phase: .changed)
    input.touchScroll(.zero, at: landed, picture: picture, display: picture, phase: .ended)
    #expect(!input.touchLift(CGPoint(x: 0, y: -2_000), picture: picture, display: picture, at: .zero))
    let coasted = sent.all.contains { message in
      guard case .scroll(let scroll) = message else {
        return false
      }
      return scroll.momentum != .none
    }
    #expect(!coasted)
  }

  @Test("a scroll begun while another display was awaited never coasts, though it shows before the fingers lift")
  func fencedScrollNeverCoasts() {
    let (input, sent, _) = Self.stage()
    input.awaitDisplay()
    input.touchScroll(CGPoint(x: 0, y: -10), at: landed, picture: picture, display: picture, phase: .began)
    input.displayShown()
    input.touchScroll(.zero, at: landed, picture: picture, display: picture, phase: .ended)
    #expect(!input.touchLift(CGPoint(x: 0, y: -2_000), picture: picture, display: picture, at: .zero))
    input.awaitDisplay()
    input.scroll(CGPoint(x: 0, y: -40), phase: .began, at: landed, in: picture)
    input.displayShown()
    input.scroll(.zero, phase: .ended, at: landed, in: picture)
    #expect(!input.lift(CGPoint(x: 0, y: -2_000), at: .zero))
    let coasted = sent.all.contains { message in
      guard case .scroll(let scroll) = message else {
        return false
      }
      return scroll.momentum != .none
    }
    #expect(!coasted)
  }

  // Two fingers scroll a little where they landed, then lift.
  private func scroll(_ input: StageInput) {
    input.touchScroll(CGPoint(x: 0, y: -10), at: landed, picture: picture, display: picture, phase: .began)
    input.touchScroll(.zero, at: landed, picture: picture, display: picture, phase: .ended)
  }

  // Input controlling Studio over a visit that lets what lands at a place through only while the last told says so,
  // and what lets go always, as a visit does, and what it sent.
  private static func stage(
    haptics: HapticPlayer = .none
  ) -> (StageInput, Recorder<InputMessage>, Recorder<Bool>) {
    let clipboard = MobileClipboard(.empty)
    let input = StageInput(
      clipboard: clipboard,
      choice: { KeyboardChoice() },
      clock: ManualClock(),
      hapticPlayer: haptics,
      playsHaptics: { true }
    )
    let sent = Recorder<InputMessage>()
    let lands = Recorder<Bool>()
    let visit = VisitInput(
      clipboard: clipboard.reader(),
      aim: { message in message.place == nil || message.releases || lands.last != false ? message : nil },
      send: { sent.record($0) }
    )
    input.begin(visit)
    input.show(.controlling)
    return (input, sent, lands)
  }
}
