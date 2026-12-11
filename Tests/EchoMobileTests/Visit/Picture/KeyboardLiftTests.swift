import CoreGraphics
import Testing

@testable import EchoMobile

struct KeyboardLiftTests {
  // A picture from the room's top to 800 points down, under a row whose top is at 760.
  private let bottom: CGFloat = 800
  private let cover: CGFloat = 760

  @Test("a place the cover would hide lifts the picture just enough to show it above the cover")
  func lifts() {
    let lift = KeyboardLift.lift(.zero, place: 780, cover: cover, bottom: bottom)
    #expect(lift == 36)
    #expect(780 - lift == cover - KeyboardLift.margin)
  }

  @Test("a place already clear lifts nothing")
  func clear() {
    #expect(KeyboardLift.lift(.zero, place: 400, cover: cover, bottom: bottom) == .zero)
    #expect(KeyboardLift.lift(20, place: 400, cover: cover, bottom: bottom) == 20)
  }

  @Test("a place under the bar lowers the picture again")
  func lowers() {
    let lift = KeyboardLift.lift(36, place: 30, cover: cover, bottom: bottom)
    #expect(lift == 14)
    #expect(30 - lift == KeyboardLift.margin)
    #expect(KeyboardLift.lift(36, place: 4, cover: cover, bottom: bottom) == .zero)
  }

  @Test("a place that can't clear both the cover and the bar stays clear of the cover, the same on every call")
  func coverWinsSteadily() {
    let first = KeyboardLift.lift(.zero, place: 15, cover: 20, bottom: bottom)
    #expect(first == 11)
    #expect(15 - first == 20 - KeyboardLift.margin)
    #expect(KeyboardLift.lift(first, place: 15, cover: 20, bottom: bottom) == first)
  }

  @Test("the picture never lifts past its own bottom")
  func neverPastItsBottom() {
    #expect(KeyboardLift.lift(.zero, place: 799, cover: 790, bottom: bottom) == 10)
    #expect(KeyboardLift.lift(.zero, place: 700, cover: 690, bottom: 690) == .zero)
  }

  @Test("with no place nothing lifts")
  func noPlace() {
    #expect(KeyboardLift.lift(36, place: nil, cover: cover, bottom: bottom) == .zero)
  }

  @Test("the cover going lets the picture back down")
  func coverGoes() {
    #expect(KeyboardLift.lift(36, place: 780, cover: nil, bottom: bottom) == .zero)
  }

  @Test("the Mac's bottom edge as the place lifts the picture by the whole cover")
  func bottomEdge() {
    #expect(KeyboardLift.lift(.zero, place: bottom, cover: cover, bottom: bottom) == bottom - cover)
  }

  @Test("the lift is in whole points, so the picture's pixels stay on the screen's")
  func wholePoints() {
    #expect(KeyboardLift.lift(.zero, place: 760.4, cover: 750.5, bottom: bottom) == 26)
    #expect(KeyboardLift.lift(.zero, place: 799, cover: 750.5, bottom: bottom) == 49)
  }
}
