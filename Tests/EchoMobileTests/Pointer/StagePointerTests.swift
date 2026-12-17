import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

struct StagePointerTests {
  private let picture = CGSize(width: 1000, height: 500)
  private let middle = CGPoint(x: 500, y: 250)
  // The middle of the picture, as a fraction of it on the wire.
  private let half: UInt16 = 32_768

  @Test("a press moves the pointer there first, then clicks with its count")
  func pressMovesThenClicks() throws {
    var pointer = StagePointer()
    let first = pointer.press(Click.primary, at: middle, in: picture, time: .zero)
    #expect(first == [try move(half, half, []), try click(down: true, count: 1, half, half)])
    _ = pointer.release(Click.primary, at: middle, in: picture)
    let second = pointer.press(Click.primary, at: middle, in: picture, time: .milliseconds(200))
    #expect(second.last == (try click(down: true, count: 2, half, half)))
  }

  @Test("files let go on the picture land where a press there would, and nowhere when let go beside it")
  func dropPlace() {
    let place = StagePointer.place(middle, in: picture)
    #expect(place?.x == half)
    #expect(place?.y == half)
    #expect(StagePointer.place(CGPoint(x: -10, y: 10), in: picture) == nil)
    #expect(StagePointer.place(CGPoint(x: 500, y: 600), in: picture) == nil)
  }

  @Test("a press outside the picture sends nothing, nor does its release; a press inside is released even outside it")
  func outsideAndRelease() throws {
    var pointer = StagePointer()
    let outside = CGPoint(x: -10, y: 10)
    let pressed = pointer.press(Click.primary, at: outside, in: picture, time: .zero)
    #expect(pressed.isEmpty)
    #expect(pointer.release(Click.primary, at: outside, in: picture) == nil)
    _ = pointer.press(Click.primary, at: middle, in: picture, time: .seconds(1))
    #expect(pointer.release(Click.primary, at: outside, in: picture) != nil)
  }

  @Test("a hover outside the picture isn't the Mac's, but a drag that leaves it keeps its button there")
  func hoverAndDrag() throws {
    var pointer = StagePointer()
    let outside = CGPoint(x: 1200, y: 600)
    #expect(pointer.move(to: outside, in: picture) == nil)
    _ = pointer.press(Click.primary, at: middle, in: picture, time: .zero)
    #expect(pointer.move(to: outside, in: picture) == (try move(UInt16.max, UInt16.max, .left)))
  }

  @Test("a let go forgets the buttons held and counts the next click as one")
  func letGoForgets() throws {
    var pointer = StagePointer()
    _ = pointer.press(Click.primary, at: middle, in: picture, time: .zero)
    pointer.letGo()
    #expect(pointer.move(to: CGPoint(x: 1200, y: 600), in: picture) == nil)
    let again = pointer.press(Click.primary, at: middle, in: picture, time: .milliseconds(100))
    #expect(again.last == (try click(down: true, count: 1, half, half)))
  }

  @Test("a fast lift coasts, and a let go stops it")
  func letGoStopsCoast() {
    var pointer = StagePointer()
    _ = pointer.scroll(CGPoint(x: 0, y: -40), phase: .began, at: middle, in: picture)
    _ = pointer.scroll(.zero, phase: .ended, at: middle, in: picture)
    let coasts = pointer.lift(CGPoint(x: 0, y: -2_000), at: .zero)
    #expect(coasts)
    #expect(pointer.isCoasting)
    pointer.letGo()
    #expect(!pointer.isCoasting)
  }

  @Test("a trackpad's scroll moves the pointer to where it begins before it scrolls, after a coast under way ends")
  func scrollMovesFirst() throws {
    var pointer = StagePointer()
    _ = pointer.scroll(CGPoint(x: 0, y: -40), phase: .began, at: .zero, in: picture)
    _ = pointer.scroll(.zero, phase: .ended, at: .zero, in: picture)
    _ = pointer.lift(CGPoint(x: 0, y: -2_000), at: .zero)
    _ = pointer.coast(at: .milliseconds(20))
    let began = pointer.scroll(CGPoint(x: 0, y: 6), phase: .began, at: middle, in: picture)
    let coastEnds = Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended)
    let scroll = Scroll(dx: 0, dy: Scroll.units(6), lines: false, phase: .began, momentum: .none)
    #expect(began == [.scroll(coastEnds), try move(half, half, []), .scroll(scroll)])
    let changed = pointer.scroll(CGPoint(x: 0, y: 6), phase: .changed, at: .zero, in: picture)
    #expect(changed.count == 1)
  }

  private func move(_ x: UInt16, _ y: UInt16, _ buttons: PointerButtons) throws -> InputMessage {
    .pointer(try #require(Pointer(x: x, y: y, buttons: buttons)))
  }

  private func click(down: Bool, count: UInt8, _ x: UInt16, _ y: UInt16) throws -> InputMessage {
    .click(try #require(Click(button: Click.primary, down: down, count: count, x: x, y: y)))
  }

  @Test("a finger's tap moves the pointer and clicks down and up at once, and a counted tap clicks where its row began")
  func fingerTaps() throws {
    var pointer = StagePointer()
    let reach = ClickCount.fingerReach
    let first = pointer.tap(Click.primary, at: middle, in: picture, time: .zero, reach: reach)
    #expect(
      first == [
        try move(half, half, []), try click(down: true, count: 1, half, half),
        try click(down: false, count: 1, half, half),
      ]
    )
    let nearby = CGPoint(x: 512, y: 241)
    let second = pointer.tap(Click.primary, at: nearby, in: picture, time: .milliseconds(300), reach: reach)
    #expect(
      second == [
        try move(half, half, []), try click(down: true, count: 2, half, half),
        try click(down: false, count: 2, half, half),
      ]
    )
    let far = pointer.tap(Click.primary, at: .zero, in: picture, time: .milliseconds(600), reach: reach)
    #expect(far.last == (try click(down: false, count: 1, 0, 0)))
  }

  @Test("a tap counted with a press clicks where the press was, not where an older row of taps began")
  func tapAfterPress() throws {
    var pointer = StagePointer()
    let reach = ClickCount.fingerReach
    _ = pointer.tap(Click.primary, at: .zero, in: picture, time: .zero, reach: reach)
    _ = pointer.press(Click.primary, at: middle, in: picture, time: .seconds(1))
    _ = pointer.release(Click.primary, at: middle, in: picture)
    let tap = pointer.tap(Click.primary, at: CGPoint(x: 505, y: 250), in: picture, time: .seconds(1.2), reach: reach)
    #expect(tap.last == (try click(down: false, count: 2, half, half)))
  }

  @Test("a press after starting over counts one however soon after a tap, so a drag a tap armed is no double click")
  func startOver() throws {
    var pointer = StagePointer()
    _ = pointer.tap(Click.primary, at: middle, in: picture, time: .zero, reach: ClickCount.pointerReach)
    pointer.startOver()
    let drag = pointer.press(Click.primary, at: middle, in: picture, time: .milliseconds(200))
    #expect(drag.last == (try click(down: true, count: 1, half, half)))
  }

  @Test("a move to the picture's far edge goes, to the display's own edge, where the Mac shows its hidden Dock")
  func farEdge() throws {
    let pointer = StagePointer()
    let edge = CGPoint(x: picture.width, y: picture.height)
    #expect(pointer.move(to: edge, in: picture) == (try move(UInt16.max, UInt16.max, [])))
  }

  @Test("fingers scroll the Mac's content as far as they moved over the picture, and coast at their speed there")
  func touchScroll() {
    var pointer = StagePointer()
    let display = CGSize(width: 2000, height: 1000)
    let scrolls = pointer.touchScroll(CGPoint(x: 0, y: -10), picture: picture, display: display, phase: .began)
    #expect(scrolls == [.scroll(Scroll(dx: 0, dy: -2_000, lines: false, phase: .began, momentum: .none))])
    // 4 and 6 points a second over the picture are 8 and 12 on the Mac, either side of the slowest coast.
    let slow = pointer.touchLift(CGPoint(x: 0, y: -4), picture: picture, display: display, at: .zero)
    let flick = pointer.touchLift(CGPoint(x: 0, y: -6), picture: picture, display: display, at: .zero)
    #expect(!slow)
    #expect(flick)
  }

  @Test("a secondary click sends one down and one up, each counted one, after the pointer moves there")
  func secondaryClick() throws {
    var pointer = StagePointer()
    let pressed = pointer.press(Click.secondary, at: middle, in: picture, time: .zero)
    let released = pointer.release(Click.secondary, at: middle, in: picture)
    let down = try #require(Click(button: Click.secondary, down: true, count: 1, x: half, y: half))
    let up = try #require(Click(button: Click.secondary, down: false, count: 1, x: half, y: half))
    #expect(pressed == [try move(half, half, []), .click(down)])
    #expect(released == .click(up))
  }
}
