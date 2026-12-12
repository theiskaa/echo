import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

struct TouchCursorTests {
  // A 14-inch MacBook Pro's display in its points, and as fitted on an iPad Air.
  private let display = CGSize(width: 1512, height: 982)
  private let iPad = CGSize(width: 1300, height: 844)
  private let slow: CGFloat = 100
  private let now = Duration.seconds(10)
  // A room across which a slow finger moves the pointer one of the Mac's points for a point of glass.
  private var room: CGFloat {
    display.width * PointerAcceleration.least
  }
  private let iPadRoom: CGFloat = 820

  @Test("it starts in the display's middle")
  func startsInTheMiddle() {
    let cursor = TouchCursor()
    #expect(cursor.point(in: display) == CGPoint(x: 756, y: 491))
  }

  @Test("a slow finger's swipe across its room moves it as far across the display on a phone as on an iPad")
  func slowFinger() {
    var onIPad = TouchCursor()
    var onPhone = TouchCursor()
    let fromIPad = onIPad.move(step(CGPoint(x: 80, y: -60), room: iPadRoom), in: display)
    let fromPhone = onPhone.move(step(CGPoint(x: 40, y: -30), room: iPadRoom / 2), in: display)
    #expect(fromPhone == fromIPad)
    #expect(fromPhone.x > display.width / 2)
    #expect(fromPhone.y < display.height / 2)
  }

  @Test("a slow finger moves it one of the Mac's points a point of glass in a room the display's least gain across")
  func slowFingerGain() {
    var cursor = TouchCursor()
    let moved = cursor.move(step(CGPoint(x: 40, y: -30)), in: display)
    #expect(abs(moved.x - 796) < 0.001)
    #expect(abs(moved.y - 461) < 0.001)
  }

  @Test("a fast finger moves it farther, at most as far as the gain's most, once its speed has held a moment")
  func fastFinger() {
    var cursor = TouchCursor()
    _ = cursor.lands(at: now)
    let fastest = 10 * PointerAcceleration.most / PointerAcceleration.least
    let first = cursor.move(step(CGPoint(x: 10, y: 0), speed: 5_000, at: now + .milliseconds(8)), in: display)
    #expect(first.x - 756 < fastest)
    let held = cursor.move(step(CGPoint(x: 10, y: 0), speed: 5_000, at: now + .seconds(1)), in: display)
    #expect(abs(held.x - first.x - fastest) < 0.01)
  }

  @Test("it stops at the display's edges, and pushing on holds it there")
  func edges() {
    var cursor = TouchCursor()
    #expect(cursor.move(step(CGPoint(x: 0, y: 600)), in: display).y == 982)
    let pushed = cursor.move(step(CGPoint(x: -900, y: 50)), in: display)
    #expect(pushed == CGPoint(x: 0, y: 982))
    #expect(cursor.place == CGPoint(x: 0, y: 1))
  }

  @Test("moves too small for the wire's step add up, though each is sent and noted at the step it was")
  func smallMovesAddUp() {
    var cursor = TouchCursor()
    let start = cursor.place.x
    for _ in 1...100 {
      _ = cursor.move(step(CGPoint(x: 0.004, y: 0)), in: display)
      cursor.put(x: Pointer.position(cursor.place.x), y: Pointer.position(cursor.place.y))
    }
    #expect(abs((cursor.place.x - start) * display.width - 0.4) < 0.001)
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

  // A finger's step by `travel`, slow unless it says, in the room unless it says.
  private func step(
    _ travel: CGPoint,
    speed: CGFloat? = nil,
    at time: Duration? = nil,
    room: CGFloat? = nil
  ) -> FingerMove {
    FingerMove(
      travel: travel,
      speed: speed ?? slow,
      time: time ?? now,
      display: display,
      room: room ?? self.room
    )
  }
}
