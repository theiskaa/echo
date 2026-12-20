import CoreGraphics
import Testing

@testable import EchoMobile

struct KeyboardLiftTests {
  // A picture from the room's top to 800 points down, under a row whose top is at 760.
  private let bottom: CGFloat = 800
  private let cover: CGFloat = 760

  @Test("a place the cover would hide lifts the picture just enough to show it above the cover")
  func lifts() {
    let lift = KeyboardLift.lift(.zero, place: 780, cover: cover, top: .zero, bottom: bottom)
    #expect(lift == 36)
    #expect(780 - lift == cover - KeyboardLift.margin)
  }

  @Test("a place already clear lifts nothing")
  func clear() {
    #expect(KeyboardLift.lift(.zero, place: 400, cover: cover, top: .zero, bottom: bottom) == .zero)
    #expect(KeyboardLift.lift(20, place: 400, cover: cover, top: .zero, bottom: bottom) == 20)
  }

  @Test("a place under the bar lowers the picture again")
  func lowers() {
    let lift = KeyboardLift.lift(36, place: 30, cover: cover, top: .zero, bottom: bottom)
    #expect(lift == 14)
    #expect(30 - lift == KeyboardLift.margin)
    #expect(KeyboardLift.lift(36, place: 4, cover: cover, top: .zero, bottom: bottom) == .zero)
  }

  @Test("a place that can't clear both the cover and the bar stays clear of the cover, the same on every call")
  func coverWinsSteadily() {
    let first = KeyboardLift.lift(.zero, place: 15, cover: 20, top: .zero, bottom: bottom)
    #expect(first == 11)
    #expect(15 - first == 20 - KeyboardLift.margin)
    #expect(KeyboardLift.lift(first, place: 15, cover: 20, top: .zero, bottom: bottom) == first)
  }

  @Test("the picture never lifts past its own bottom")
  func neverPastItsBottom() {
    #expect(KeyboardLift.lift(.zero, place: 799, cover: 790, top: .zero, bottom: bottom) == 10)
    #expect(KeyboardLift.lift(.zero, place: 700, cover: 690, top: .zero, bottom: 690) == .zero)
  }

  @Test("with no place, a picture already at the room's top lifts nothing")
  func noPlace() {
    #expect(KeyboardLift.lift(36, place: nil, cover: cover, top: .zero, bottom: bottom) == .zero)
  }

  @Test("the cover going lets the picture back down")
  func coverGoes() {
    #expect(KeyboardLift.lift(36, place: 780, cover: nil, top: .zero, bottom: bottom) == .zero)
  }

  @Test("the Mac's bottom edge as the place lifts the picture by the whole cover")
  func bottomEdge() {
    #expect(KeyboardLift.lift(.zero, place: bottom, cover: cover, top: .zero, bottom: bottom) == bottom - cover)
  }

  @Test("the lift is in whole points, so the picture's pixels stay on the screen's")
  func wholePoints() {
    #expect(KeyboardLift.lift(.zero, place: 760.4, cover: 750.5, top: .zero, bottom: bottom) == 26)
    #expect(KeyboardLift.lift(.zero, place: 799, cover: 750.5, top: .zero, bottom: bottom) == 49)
  }

  @Test("in a narrow window a picture that fits above the keyboard stands centred between the room's top and the cover")
  func narrowWindow() {
    let lift = KeyboardLift.lift(.zero, place: nil, cover: 334, top: 252, bottom: 548)
    #expect(lift == 233)
    #expect(252 - lift == 334 - (548 - lift))
    #expect(KeyboardLift.lift(lift, place: 540, cover: 334, top: 252, bottom: 548) == lift)
  }

  @Test("in full screen a picture as tall as the room lifts with the keyboard as it did")
  func fullScreen() {
    #expect(KeyboardLift.lift(.zero, place: nil, cover: 448, top: .zero, bottom: 840) == .zero)
    #expect(KeyboardLift.lift(.zero, place: 700, cover: 448, top: .zero, bottom: 840) == 268)
    #expect(KeyboardLift.lift(268, place: 300, cover: 448, top: .zero, bottom: 840) == 268)
  }

  @Test("a picture taller than the uncovered room rises at least until it meets the room's top")
  func meetsTheTop() {
    #expect(KeyboardLift.lift(.zero, place: nil, cover: 448, top: 70, bottom: 830) == 70)
    #expect(KeyboardLift.lift(70, place: 90, cover: 448, top: 70, bottom: 830) == 70)
    #expect(KeyboardLift.lift(.zero, place: 820, cover: 448, top: 70, bottom: 830) == 382)
  }

  @Test("a hardware keyboard's bar lifts a full screen picture only for a place under it, and centres a narrow one")
  func hardwareBar() {
    #expect(KeyboardLift.lift(.zero, place: nil, cover: 798, top: .zero, bottom: 840) == .zero)
    #expect(KeyboardLift.lift(.zero, place: 830, cover: 798, top: .zero, bottom: 840) == 42)
    #expect(KeyboardLift.lift(.zero, place: nil, cover: 758, top: 252, bottom: 548) == 21)
  }

  @Test("the place the person works at shows 16 points clear of what covers it")
  func margin() {
    #expect(KeyboardLift.margin == 16)
  }
}
