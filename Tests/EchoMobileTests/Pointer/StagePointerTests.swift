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

  @Test("a press outside the picture sends nothing, and a release always goes")
  func outsideAndRelease() throws {
    var pointer = StagePointer()
    let pressed = pointer.press(Click.primary, at: CGPoint(x: -10, y: 10), in: picture, time: .zero)
    #expect(pressed.isEmpty)
    let released = pointer.release(Click.primary, at: CGPoint(x: -10, y: 10), in: picture)
    #expect(released != nil)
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
    _ = pointer.scroll(CGPoint(x: 0, y: -40), phase: .began)
    _ = pointer.scroll(.zero, phase: .ended)
    let coasts = pointer.lift(CGPoint(x: 0, y: -2_000), at: .zero)
    #expect(coasts)
    #expect(pointer.isCoasting)
    pointer.letGo()
    #expect(!pointer.isCoasting)
  }

  private func move(_ x: UInt16, _ y: UInt16, _ buttons: PointerButtons) throws -> InputMessage {
    .pointer(try #require(Pointer(x: x, y: y, buttons: buttons)))
  }

  private func click(down: Bool, count: UInt8, _ x: UInt16, _ y: UInt16) throws -> InputMessage {
    .click(try #require(Click(button: Click.primary, down: down, count: count, x: x, y: y)))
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
