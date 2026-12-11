import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

struct TouchCursorTests {
  // A 14-inch MacBook Pro's display in its points, fitted on an iPad Air and on an upright phone.
  private let display = CGSize(width: 1512, height: 982)
  private let iPad = CGSize(width: 1300, height: 844)
  private let phone = CGSize(width: 386, height: 251)
  private let slow: CGFloat = 100
  private let now = Duration.seconds(10)

  @Test("it starts in the display's middle")
  func startsInTheMiddle() {
    let cursor = TouchCursor()
    #expect(cursor.point(in: display) == CGPoint(x: 756, y: 491))
  }

  @Test("a slow finger moves it one and a half of the Mac's points for each point of glass, on a phone as on an iPad")
  func slowFinger() {
    var onIPad = TouchCursor()
    var onPhone = TouchCursor()
    let travel = CGPoint(x: 40, y: -30)
    let fromIPad = onIPad.move(by: travel, speed: slow, at: now, display: display, in: display)
    let fromPhone = onPhone.move(by: travel, speed: slow, at: now, display: display, in: display)
    #expect(fromIPad == CGPoint(x: 816, y: 446))
    #expect(fromPhone == fromIPad)
    #expect(onPhone.point(in: phone).x - phone.width / 2 < travel.x)
  }

  @Test("a fast finger moves it farther, at most three times as far, once its speed has held a moment")
  func fastFinger() {
    var cursor = TouchCursor()
    _ = cursor.lands(at: now)
    let first = cursor.move(
      by: CGPoint(x: 10, y: 0),
      speed: 5_000,
      at: now + .milliseconds(8),
      display: display,
      in: display
    )
    #expect(first.x - 756 < 45)
    let later = now + .seconds(1)
    let held = cursor.move(by: CGPoint(x: 10, y: 0), speed: 5_000, at: later, display: display, in: display)
    #expect(abs(held.x - first.x - 45) < 0.01)
  }

  @Test("it stops at the display's edges, and pushing on holds it there")
  func edges() {
    var cursor = TouchCursor()
    #expect(cursor.move(by: CGPoint(x: 0, y: 400), speed: slow, at: now, display: display, in: display).y == 982)
    let pushed = cursor.move(by: CGPoint(x: -900, y: 50), speed: slow, at: now, display: display, in: display)
    #expect(pushed == CGPoint(x: 0, y: 982))
    #expect(cursor.place == CGPoint(x: 0, y: 1))
  }

  @Test("moves too small for the wire's step add up, though each is sent and noted at the step it was")
  func smallMovesAddUp() {
    var cursor = TouchCursor()
    let start = cursor.place.x
    for _ in 1...100 {
      _ = cursor.move(by: CGPoint(x: 0.004, y: 0), speed: slow, at: now, display: display, in: display)
      cursor.put(x: Pointer.position(cursor.place.x), y: Pointer.position(cursor.place.y))
    }
    #expect(abs((cursor.place.x - start) * display.width - 0.6) < 0.001)
  }

  @Test("it goes where the Mac's pointer was sent, from another place")
  func putFromTheWire() {
    var cursor = TouchCursor()
    cursor.put(x: 0, y: UInt16.max)
    #expect(cursor.place == CGPoint(x: 0, y: 1))
  }

  @Test("it can be put where a touch left the Mac's pointer, and stays there as the picture's scale changes")
  func put() {
    var cursor = TouchCursor()
    cursor.put(at: CGPoint(x: 250, y: 150), in: iPad)
    #expect(abs(cursor.point(in: CGSize(width: 2600, height: 1688)).x - 500) < 0.001)
  }

  @Test("a touch within half a second of a tap's lift drags; one later, or a second after it, only moves")
  func armedDrag() {
    var cursor = TouchCursor()
    let untapped = cursor.lands(at: .seconds(1))
    cursor.tapped(at: .seconds(2))
    let soon = cursor.lands(at: .seconds(2) + .milliseconds(450))
    let again = cursor.lands(at: .seconds(2) + .milliseconds(500))
    cursor.tapped(at: .seconds(3))
    let late = cursor.lands(at: .seconds(3) + .milliseconds(501))
    #expect([untapped, soon, again, late] == [false, true, false, false])
  }
}
