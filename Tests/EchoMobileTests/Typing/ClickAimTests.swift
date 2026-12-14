import CoreGraphics
import Testing

@testable import EchoMobile

struct ClickAimTests {
  // Studio's display, 1,440 by 900 points, on which the box is a ninth of the width and 32 points tall.
  private let display = CGSize(width: 1440, height: 900)
  private let place = CGPoint(x: 0.5, y: 0.9)

  @Test("typing that starts soon after a click aims at a field-sized box about the place clicked")
  func typingSoonAfter() throws {
    var aim = ClickAim()
    aim.clicked(place, at: .seconds(3))
    aim.typed(at: .seconds(6))
    let box = try #require(aim.box(on: display))
    #expect(abs(box.midX - place.x) < 0.0001)
    #expect(abs(box.midY - place.y) < 0.0001)
    #expect(abs(box.width - 160.0 / 1440) < 0.0001)
    #expect(aim.place == place)
    #expect(abs(box.height - 32.0 / 900) < 0.0001)
  }

  @Test("a click alone, or typing that starts long after it, aims at nothing")
  func notTyping() {
    var aim = ClickAim()
    aim.clicked(place, at: .seconds(3))
    #expect(aim.box(on: display) == nil)
    aim.typed(at: .seconds(14))
    #expect(aim.box(on: display) == nil)
  }

  @Test("typing kept up long after its start stays aimed at the click, until the next click waits for typing again")
  func keptUntilTheNextClick() {
    var aim = ClickAim()
    aim.clicked(place, at: .seconds(3))
    aim.typed(at: .seconds(4))
    aim.typed(at: .seconds(60))
    #expect(aim.box(on: display) != nil)
    aim.clicked(CGPoint(x: 0.1, y: 0.1), at: .seconds(61))
    #expect(aim.box(on: display) == nil)
  }

  @Test("a box about a click at the display's corner is cut to the display, and the place clicked stays in it")
  func insideTheDisplay() throws {
    var aim = ClickAim()
    let corner = CGPoint(x: 0.995, y: 0.999)
    aim.clicked(corner, at: .zero)
    aim.typed(at: .zero)
    let box = try #require(aim.box(on: display))
    #expect(abs(box.maxX - 1) < 0.0001)
    #expect(abs(box.maxY - 1) < 0.0001)
    #expect(box.contains(corner))
  }

  @Test("focus newly placed forgets a place typed at, as Tab moves on from it, and keeps one not yet typed at")
  func focusMoved() {
    var aim = ClickAim()
    aim.clicked(place, at: .zero)
    aim.focusMoved()
    aim.typed(at: .seconds(1))
    #expect(aim.place == place)
    aim.focusMoved()
    #expect(aim.place == nil)
    #expect(aim.box(on: display) == nil)
  }

  @Test("a place forgotten, or a display of no known size, aims at nothing")
  func forgotten() {
    var aim = ClickAim()
    aim.clicked(place, at: .zero)
    aim.typed(at: .zero)
    #expect(aim.box(on: nil) == nil)
    aim.forget()
    #expect(aim.box(on: display) == nil)
  }
}
